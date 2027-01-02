import type { VercelRequest, VercelResponse } from '@vercel/node';
import { z } from 'zod';
import { handleCors, verifyAuth } from '../lib/auth';
import { getSql } from '../lib/db';

const dateKeyRegex = /^\d{4}-\d{2}-\d{2}$/;

const bodyMetricSchema = z.object({
  metric_date: z.string().regex(dateKeyRegex),
  weight_kg: z.number().nullable().optional(),
  body_fat_pct: z.number().nullable().optional(),
  bmi: z.number().nullable().optional(),
  steps: z.number().int().min(0).default(0),
  watch_steps: z.number().int().min(0).default(0),
  watch_step_source: z.string().max(120).nullable().optional(),
  calories_consumed: z.number().int().min(0).default(0),
  calories_goal: z.number().int().min(0).nullable().optional(),
  calories_burned: z.number().int().min(0).default(0),
  protein_g: z.number().min(0).nullable().optional(),
  protein_goal_g: z.number().min(0).nullable().optional(),
  carbs_g: z.number().min(0).nullable().optional(),
  carbs_goal_g: z.number().min(0).nullable().optional(),
  fat_g: z.number().min(0).nullable().optional(),
  fat_goal_g: z.number().min(0).nullable().optional(),
  workout_minutes: z.number().int().min(0).default(0),
  workouts_count: z.number().int().min(0).default(0),
  activity_name: z.string().max(120).nullable().optional(),
  activity_source: z.string().max(120).nullable().optional(),
  fitia_success_override: z.boolean().nullable().optional(),
  source: z.string().max(40).default('apple_health'),
  nutrition_source: z.string().max(40).nullable().optional(),
  updated_at: z.string().datetime(),
});

const dailyGoalSchema = z.object({
  id: z.string().min(1).max(128),
  title: z.string().min(1).max(200),
  date_key: z.string().regex(dateKeyRegex).optional(),
  category: z.string().max(60).default('General'),
  position: z.number().int().default(0),
  is_active: z.boolean().default(true),
  created_at: z.string().datetime(),
  updated_at: z.string().datetime(),
});

const goalLogSchema = z.object({
  id: z.string().min(1).max(128),
  goal_id: z.string().min(1).max(128),
  log_date: z.string().regex(dateKeyRegex),
  completed: z.boolean(),
  updated_at: z.string().datetime(),
});

const syncPayloadSchema = z.object({
  body_daily_metrics: z.array(bodyMetricSchema).default([]),
  mind_daily_goals: z.array(dailyGoalSchema).default([]),
  mind_goal_logs: z.array(goalLogSchema).default([]),
  spirit_items: z.array(dailyGoalSchema).default([]),
  spirit_goal_logs: z.array(goalLogSchema).default([]),
});

function formatIsoDate(value: unknown): string | null {
  if (!value) return null;
  if (typeof value === 'string') return value.slice(0, 10);
  if (value instanceof Date) return value.toISOString().slice(0, 10);
  return String(value).slice(0, 10);
}

/**
 * POST /api/sync
 * Performs last-write-wins upsert for all 3 Trivo dimensions (Cuerpo, Mente, Espíritu)
 * and returns the merged cloud state from Vercel Postgres / Neon.
 */
export default async function handler(req: VercelRequest, res: VercelResponse) {
  if (handleCors(req, res)) return;
  if (req.method !== 'POST') {
    return res.status(405).json({ ok: false, error: 'Method not allowed' });
  }
  if (!verifyAuth(req, res)) return;

  const parsed = syncPayloadSchema.safeParse(req.body ?? {});
  if (!parsed.success) {
    return res.status(400).json({
      ok: false,
      error: 'Invalid sync payload',
      details: parsed.error.flatten(),
    });
  }

  try {
    const sql = getSql();
    const {
      body_daily_metrics: bodyMetrics,
      mind_daily_goals: mindGoals,
      mind_goal_logs: mindLogs,
      spirit_items: spiritItems,
      spirit_goal_logs: spiritLogs,
    } = parsed.data;

    for (const m of bodyMetrics) {
      await sql`
        INSERT INTO body_daily_metrics (
          metric_date, weight_kg, body_fat_pct, bmi, steps,
          watch_steps, watch_step_source,
          calories_consumed, calories_goal, calories_burned,
          protein_g, protein_goal_g, carbs_g, carbs_goal_g, fat_g, fat_goal_g,
          workout_minutes, workouts_count, activity_name, activity_source,
          fitia_success_override, source, nutrition_source, updated_at
        )
        VALUES (
          ${m.metric_date}, ${m.weight_kg ?? null}, ${m.body_fat_pct ?? null}, ${m.bmi ?? null},
          ${m.steps}, ${m.watch_steps}, ${m.watch_step_source ?? null},
          ${m.calories_consumed}, ${m.calories_goal ?? null}, ${m.calories_burned},
          ${m.protein_g ?? null}, ${m.protein_goal_g ?? null}, ${m.carbs_g ?? null},
          ${m.carbs_goal_g ?? null}, ${m.fat_g ?? null}, ${m.fat_goal_g ?? null},
          ${m.workout_minutes}, ${m.workouts_count}, ${m.activity_name ?? null},
          ${m.activity_source ?? null}, ${m.fitia_success_override ?? null},
          ${m.source}, ${m.nutrition_source ?? null}, ${m.updated_at}
        )
        ON CONFLICT (metric_date) DO UPDATE SET
          weight_kg = EXCLUDED.weight_kg,
          body_fat_pct = EXCLUDED.body_fat_pct,
          bmi = EXCLUDED.bmi,
          steps = EXCLUDED.steps,
          watch_steps = EXCLUDED.watch_steps,
          watch_step_source = EXCLUDED.watch_step_source,
          calories_consumed = EXCLUDED.calories_consumed,
          calories_goal = EXCLUDED.calories_goal,
          calories_burned = EXCLUDED.calories_burned,
          protein_g = EXCLUDED.protein_g,
          protein_goal_g = EXCLUDED.protein_goal_g,
          carbs_g = EXCLUDED.carbs_g,
          carbs_goal_g = EXCLUDED.carbs_goal_g,
          fat_g = EXCLUDED.fat_g,
          fat_goal_g = EXCLUDED.fat_goal_g,
          workout_minutes = EXCLUDED.workout_minutes,
          workouts_count = EXCLUDED.workouts_count,
          activity_name = EXCLUDED.activity_name,
          activity_source = EXCLUDED.activity_source,
          fitia_success_override = EXCLUDED.fitia_success_override,
          source = EXCLUDED.source,
          nutrition_source = EXCLUDED.nutrition_source,
          updated_at = EXCLUDED.updated_at
        WHERE EXCLUDED.updated_at >= body_daily_metrics.updated_at
      `;
    }

    for (const g of mindGoals) {
      await sql`
        INSERT INTO mind_daily_goals (
          id, title, category, position, is_active, created_at, updated_at
        )
        VALUES (
          ${g.id}, ${g.title}, ${g.category}, ${g.position}, ${g.is_active},
          ${g.created_at}, ${g.updated_at}
        )
        ON CONFLICT (id) DO UPDATE SET
          title = EXCLUDED.title,
          category = EXCLUDED.category,
          position = EXCLUDED.position,
          is_active = EXCLUDED.is_active,
          updated_at = EXCLUDED.updated_at
        WHERE EXCLUDED.updated_at >= mind_daily_goals.updated_at
      `;
    }

    for (const l of mindLogs) {
      await sql`
        INSERT INTO mind_goal_logs (id, goal_id, log_date, completed, updated_at)
        VALUES (${l.id}, ${l.goal_id}, ${l.log_date}, ${l.completed}, ${l.updated_at})
        ON CONFLICT (goal_id, log_date) DO UPDATE SET
          completed = EXCLUDED.completed,
          updated_at = EXCLUDED.updated_at
        WHERE EXCLUDED.updated_at >= mind_goal_logs.updated_at
      `;
    }

    for (const s of spiritItems) {
      await sql`
        INSERT INTO spirit_items (
          id, title, category, position, is_active, created_at, updated_at
        )
        VALUES (
          ${s.id}, ${s.title}, ${s.category}, ${s.position}, ${s.is_active},
          ${s.created_at}, ${s.updated_at}
        )
        ON CONFLICT (id) DO UPDATE SET
          title = EXCLUDED.title,
          category = EXCLUDED.category,
          position = EXCLUDED.position,
          is_active = EXCLUDED.is_active,
          updated_at = EXCLUDED.updated_at
        WHERE EXCLUDED.updated_at >= spirit_items.updated_at
      `;
    }

    for (const l of spiritLogs) {
      await sql`
        INSERT INTO spirit_goal_logs (id, goal_id, log_date, completed, updated_at)
        VALUES (${l.id}, ${l.goal_id}, ${l.log_date}, ${l.completed}, ${l.updated_at})
        ON CONFLICT (goal_id, log_date) DO UPDATE SET
          completed = EXCLUDED.completed,
          updated_at = EXCLUDED.updated_at
        WHERE EXCLUDED.updated_at >= spirit_goal_logs.updated_at
      `;
    }

    const [dbBody, dbGoals, dbLogs, dbSpirit, dbSpiritLogs] = await Promise.all([
      sql`SELECT * FROM body_daily_metrics ORDER BY metric_date DESC LIMIT 90`,
      sql`SELECT * FROM mind_daily_goals ORDER BY position ASC, created_at ASC`,
      sql`SELECT * FROM mind_goal_logs ORDER BY log_date DESC LIMIT 500`,
      sql`SELECT * FROM spirit_items ORDER BY position ASC, created_at ASC`,
      sql`SELECT * FROM spirit_goal_logs ORDER BY log_date DESC LIMIT 500`,
    ]);

    return res.status(200).json({
      ok: true,
      synced_at: new Date().toISOString(),
      data: {
        body_daily_metrics: dbBody.map((row) => ({
          metric_date: formatIsoDate(row.metric_date),
          weight_kg: row.weight_kg != null ? Number(row.weight_kg) : null,
          body_fat_pct: row.body_fat_pct != null ? Number(row.body_fat_pct) : null,
          bmi: row.bmi != null ? Number(row.bmi) : null,
          steps: Number(row.steps ?? 0),
          watch_steps: Number(row.watch_steps ?? 0),
          watch_step_source:
            row.watch_step_source != null ? String(row.watch_step_source) : null,
          calories_consumed: Number(row.calories_consumed ?? 0),
          calories_goal:
            row.calories_goal != null ? Number(row.calories_goal) : null,
          calories_burned: Number(row.calories_burned ?? 0),
          protein_g: row.protein_g != null ? Number(row.protein_g) : null,
          protein_goal_g:
            row.protein_goal_g != null ? Number(row.protein_goal_g) : null,
          carbs_g: row.carbs_g != null ? Number(row.carbs_g) : null,
          carbs_goal_g:
            row.carbs_goal_g != null ? Number(row.carbs_goal_g) : null,
          fat_g: row.fat_g != null ? Number(row.fat_g) : null,
          fat_goal_g: row.fat_goal_g != null ? Number(row.fat_goal_g) : null,
          workout_minutes: Number(row.workout_minutes ?? 0),
          workouts_count: Number(row.workouts_count ?? 0),
          activity_name:
            row.activity_name != null ? String(row.activity_name) : null,
          activity_source:
            row.activity_source != null ? String(row.activity_source) : null,
          fitia_success_override:
            row.fitia_success_override != null
                ? Boolean(row.fitia_success_override)
                : null,
          source: String(row.source ?? 'apple_health'),
          nutrition_source:
            row.nutrition_source != null ? String(row.nutrition_source) : null,
          updated_at: new Date(String(row.updated_at)).toISOString(),
        })),
        mind_daily_goals: dbGoals.map((row) => ({
          id: String(row.id),
          title: String(row.title),
          category: String(row.category),
          position: Number(row.position ?? 0),
          is_active: Boolean(row.is_active),
          created_at: new Date(String(row.created_at)).toISOString(),
          updated_at: new Date(String(row.updated_at)).toISOString(),
        })),
        mind_goal_logs: dbLogs.map((row) => ({
          id: String(row.id),
          goal_id: String(row.goal_id),
          log_date: formatIsoDate(row.log_date),
          completed: Boolean(row.completed),
          updated_at: new Date(String(row.updated_at)).toISOString(),
        })),
        spirit_items: dbSpirit.map((row) => ({
          id: String(row.id),
          title: String(row.title),
          category: String(row.category),
          position: Number(row.position ?? 0),
          is_active: Boolean(row.is_active),
          created_at: new Date(String(row.created_at)).toISOString(),
          updated_at: new Date(String(row.updated_at)).toISOString(),
        })),
        spirit_goal_logs: dbSpiritLogs.map((row) => ({
          id: String(row.id),
          goal_id: String(row.goal_id),
          log_date: formatIsoDate(row.log_date),
          completed: Boolean(row.completed),
          updated_at: new Date(String(row.updated_at)).toISOString(),
        })),
      },
    });
  } catch (err) {
    return res.status(500).json({
      ok: false,
      error: err instanceof Error ? err.message : 'Sync failed',
    });
  }
}
