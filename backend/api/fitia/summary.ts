import type { VercelRequest, VercelResponse } from '@vercel/node';
import { handleCors, verifyAuth } from '../../lib/auth';
import { getSql } from '../../lib/db';
import {
  FITIA_CONNECTION_ID,
  fetchFitiaDailyFromMcp,
  refreshFitiaTokenIfNeeded,
  type FitiaConnectionRow,
} from '../../lib/fitia_mcp';

const dateKeyRegex = /^\d{4}-\d{2}-\d{2}$/;

/**
 * GET /api/fitia/summary?date=YYYY-MM-DD
 *
 * Uses the stored official Fitia MCP OAuth 2.1 connection (`fitia_connections`)
 * to read live daily calories, goals, and macros from https://mcp.fitia.app/mcp.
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

  if (process.env.DATABASE_URL || process.env.POSTGRES_URL) {
    try {
      const sql = getSql();
      const rows = (await sql`
        SELECT * FROM fitia_connections WHERE id = ${FITIA_CONNECTION_ID} LIMIT 1
      `) as unknown as FitiaConnectionRow[];

      if (rows.length > 0 && rows[0].access_token) {
        const accessToken = await refreshFitiaTokenIfNeeded(rows[0]);
        const summary = await fetchFitiaDailyFromMcp(accessToken, dateKey);

        await sql`
          INSERT INTO body_daily_metrics (
            metric_date, calories_consumed, calories_goal,
            protein_g, protein_goal_g, carbs_g, carbs_goal_g,
            fat_g, fat_goal_g, nutrition_source, updated_at
          )
          VALUES (
            ${dateKey}, ${summary.calories_consumed}, ${summary.calories_goal},
            ${summary.protein_g}, ${summary.protein_goal_g}, ${summary.carbs_g}, ${summary.carbs_goal_g},
            ${summary.fat_g}, ${summary.fat_goal_g}, 'fitia_mcp', NOW()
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
            nutrition_source = 'fitia_mcp',
            updated_at = NOW()
        `;

        return res.status(200).json({
          ok: true,
          data: {
            metric_date: dateKey,
            ...summary,
            calories_remaining:
              summary.calories_goal != null
                ? summary.calories_goal - summary.calories_consumed
                : null,
            nutrition_source: 'fitia_mcp',
          },
        });
      }
    } catch (err) {
      return res.status(502).json({
        ok: false,
        error:
          err instanceof Error
            ? err.message
            : 'No se pudo consultar el MCP oficial de Fitia.',
      });
    }
  }

  return res.status(404).json({
    ok: false,
    code: 'fitia_not_connected',
    error: 'Tocá "Conectar Fitia" en Cuerpo para autorizar tu cuenta de Fitia.',
  });
}
