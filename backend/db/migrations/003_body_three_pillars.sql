-- Migration 003: Add 3-pillar Cuerpo columns (watch steps, activity metadata, Fitia override)
-- Safe to run on an existing Neon database.

ALTER TABLE body_daily_metrics
  ADD COLUMN IF NOT EXISTS watch_steps INTEGER NOT NULL DEFAULT 0 CHECK (watch_steps >= 0),
  ADD COLUMN IF NOT EXISTS watch_step_source TEXT,
  ADD COLUMN IF NOT EXISTS activity_name TEXT,
  ADD COLUMN IF NOT EXISTS activity_source TEXT,
  ADD COLUMN IF NOT EXISTS fitia_success_override BOOLEAN;
