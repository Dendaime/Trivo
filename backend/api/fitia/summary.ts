import type { VercelRequest, VercelResponse } from '@vercel/node';
import { handleCors, verifyAuth } from '../../lib/auth';
import { getSql } from '../../lib/db';

const dateKeyRegex = /^\d{4}-\d{2}-\d{2}$/;

export interface FitiaDailySummary {
  metric_date: string;
  calories_consumed: number;
  calories_goal: number | null;
  calories_remaining: number | null;
  protein_g: number | null;
  protein_goal_g: number | null;
  carbs_g: number | null;
  carbs_goal_g: number | null;
  fat_g: number | null;
  fat_goal_g: number | null;
  nutrition_source: string;
}

/**
 * GET /api/fitia/summary?date=YYYY-MM-DD
 *
 * Read-only Fitia nutrition integration for Trivo's Cuerpo module.
 * - If FITIA_SUMMARY_ENDPOINT is configured (e.g. a Fitia MCP / fitia-cli HTTP bridge),
 *   fetches live daily macros & goals from Fitia and caches them into `body_daily_metrics`.
 * - Otherwise falls back to the latest nutrition data stored in Postgres for that date,
 *   or returns a clear `not_configured` status so the app can guide the user.
 */
export default async function handler(req: VercelRequest, res: VercelResponse) {
  if (handleCors(req, res)) return;
  if (req.method !== 'GET') {
    return res.status(405).json({ ok: false, error: 'Method not allowed' });
  }
  if (!verifyAuth(req, res)) return;

  const rawDate = typeof req.query.date === 'string' ? req.query.date : '';
  const dateKey = dateKeyRegex.test(rawDate)
    ? rawDate
    : new Date().toISOString().slice(0, 10);

  const fitiaEndpoint = process.env.FITIA_SUMMARY_ENDPOINT?.trim();
  const fitiaToken = process.env.FITIA_API_TOKEN?.trim();

  if (fitiaEndpoint) {
    try {
      const upstreamUrl = new URL(fitiaEndpoint);
      upstreamUrl.searchParams.set('date', dateKey);

      const headers: Record<string, string> = { Accept: 'application/json' };
      if (fitiaToken) {
        headers.Authorization = `Bearer ${fitiaToken}`;
      }

      const upstreamRes = await fetch(upstreamUrl.toString(), { headers });
      if (!upstreamRes.ok) {
        return res.status(502).json({
          ok: false,
          error: `Fitia bridge responded HTTP ${upstreamRes.status}`,
        });
      }

      const payload = (await upstreamRes.json()) as Record<string, unknown>;
      const consumed = Number(payload.calories_consumed ?? 0);
      const goal =
        payload.calories_goal != null ? Number(payload.calories_goal) : null;

      const summary: FitiaDailySummary = {
        metric_date: dateKey,
        calories_consumed: consumed,
        calories_goal: goal,
        calories_remaining: goal != null ? goal - consumed : null,
        protein_g: payload.protein_g != null ? Number(payload.protein_g) : null,
        protein_goal_g:
          payload.protein_goal_g != null ? Number(payload.protein_goal_g) : null,
        carbs_g: payload.carbs_g != null ? Number(payload.carbs_g) : null,
        carbs_goal_g:
          payload.carbs_goal_g != null ? Number(payload.carbs_goal_g) : null,
        fat_g: payload.fat_g != null ? Number(payload.fat_g) : null,
        fat_goal_g:
          payload.fat_goal_g != null ? Number(payload.fat_goal_g) : null,
        nutrition_source: 'fitia',
      };

      // Persist latest Fitia snapshot into Postgres if DB is configured
      if (process.env.DATABASE_URL || process.env.POSTGRES_URL) {
        const sql = getSql();
        await sql`
          INSERT INTO body_daily_metrics (
            metric_date, calories_consumed, calories_goal,
            protein_g, protein_goal_g, carbs_g, carbs_goal_g,
            fat_g, fat_goal_g, nutrition_source, updated_at
          )
          VALUES (
            ${summary.metric_date}, ${summary.calories_consumed}, ${summary.calories_goal},
            ${summary.protein_g}, ${summary.protein_goal_g}, ${summary.carbs_g}, ${summary.carbs_goal_g},
            ${summary.fat_g}, ${summary.fat_goal_g}, 'fitia', NOW()
          )
          ON CONFLICT (metric_date) DO UPDATE SET
            calories_consumed = EXCLUDED.calories_consumed,
            calories_goal = EXCLUDED.calories_goal,
            protein_g = EXCLUDED.protein_g,
            protein_goal_g = EXCLUDED.protein_goal_g,
            carbs_g = EXCLUDED.carbs_g,
            carbs_goal_g = EXCLUDED.carbs_goal_g,
            fat_g = EXCLUDED.fat_g,
            fat_goal_g = EXCLUDED.fat_goal_g,
            nutrition_source = 'fitia',
            updated_at = NOW()
        `;
      }

      return res.status(200).json({ ok: true, data: summary });
    } catch (err) {
      return res.status(502).json({
        ok: false,
        error: err instanceof Error ? err.message : 'Failed to reach Fitia bridge',
      });
    }
  }

  // Fallback: read cached nutrition summary from Postgres if available
  if (process.env.DATABASE_URL || process.env.POSTGRES_URL) {
    try {
      const sql = getSql();
      const rows = await sql`
        SELECT metric_date, calories_consumed, calories_goal,
               protein_g, protein_goal_g, carbs_g, carbs_goal_g,
               fat_g, fat_goal_g, nutrition_source
        FROM body_daily_metrics
        WHERE metric_date = ${dateKey}
        LIMIT 1
      `;
      if (rows.length > 0) {
        const row = rows[0];
        const consumed = Number(row.calories_consumed ?? 0);
        const goal = row.calories_goal != null ? Number(row.calories_goal) : null;
        return res.status(200).json({
          ok: true,
          data: {
            metric_date: dateKey,
            calories_consumed: consumed,
            calories_goal: goal,
            calories_remaining: goal != null ? goal - consumed : null,
            protein_g: row.protein_g != null ? Number(row.protein_g) : null,
            protein_goal_g:
              row.protein_goal_g != null ? Number(row.protein_goal_g) : null,
            carbs_g: row.carbs_g != null ? Number(row.carbs_g) : null,
            carbs_goal_g:
              row.carbs_goal_g != null ? Number(row.carbs_goal_g) : null,
            fat_g: row.fat_g != null ? Number(row.fat_g) : null,
            fat_goal_g: row.fat_goal_g != null ? Number(row.fat_goal_g) : null,
            nutrition_source: String(row.nutrition_source ?? 'manual'),
          },
        });
      }
    } catch {
      // Fall through to not_configured guidance
    }
  }

  return res.status(501).json({
    ok: false,
    code: 'fitia_not_configured',
    error:
      'Configurá FITIA_SUMMARY_ENDPOINT (y opcionalmente FITIA_API_TOKEN) en Vercel para leer tus macros diarios desde Fitia.',
  });
}
