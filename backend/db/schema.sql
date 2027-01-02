-- Trivo PostgreSQL Schema (Vercel Postgres / Neon)
-- Users (Google Sign-In) + 3 Dimensions: Cuerpo, Mente, Espíritu

CREATE TABLE IF NOT EXISTS users (
  id            TEXT PRIMARY KEY,
  google_sub    TEXT UNIQUE NOT NULL,
  email         TEXT UNIQUE NOT NULL,
  name          TEXT NOT NULL DEFAULT '',
  picture_url   TEXT NOT NULL DEFAULT '',
  created_at    TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  last_login_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS body_daily_metrics (
  metric_date       DATE PRIMARY KEY,
  weight_kg         NUMERIC(5, 2),
  body_fat_pct      NUMERIC(4, 1),
  bmi               NUMERIC(4, 1),
  steps                  INTEGER NOT NULL DEFAULT 0 CHECK (steps >= 0),
  watch_steps            INTEGER NOT NULL DEFAULT 0 CHECK (watch_steps >= 0),
  watch_step_source      TEXT,
  calories_consumed      INTEGER NOT NULL DEFAULT 0 CHECK (calories_consumed >= 0),
  calories_goal          INTEGER CHECK (calories_goal IS NULL OR calories_goal >= 0),
  calories_burned        INTEGER NOT NULL DEFAULT 0 CHECK (calories_burned >= 0),
  protein_g              NUMERIC(6, 1),
  protein_goal_g         NUMERIC(6, 1),
  carbs_g                NUMERIC(6, 1),
  carbs_goal_g           NUMERIC(6, 1),
  fat_g                  NUMERIC(6, 1),
  fat_goal_g             NUMERIC(6, 1),
  workout_minutes        INTEGER NOT NULL DEFAULT 0 CHECK (workout_minutes >= 0),
  workouts_count         INTEGER NOT NULL DEFAULT 0 CHECK (workouts_count >= 0),
  activity_name          TEXT,
  activity_source        TEXT,
  fitia_success_override BOOLEAN,
  source                 TEXT NOT NULL DEFAULT 'apple_health',
  nutrition_source       TEXT,
  updated_at             TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS mind_daily_goals (
  id          TEXT PRIMARY KEY,
  title       TEXT NOT NULL,
  date_key    DATE,
  category    TEXT NOT NULL DEFAULT 'General',
  position    INTEGER NOT NULL DEFAULT 0,
  is_active   BOOLEAN NOT NULL DEFAULT TRUE,
  created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at  TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS mind_goal_logs (
  id          TEXT PRIMARY KEY,
  goal_id     TEXT NOT NULL REFERENCES mind_daily_goals(id) ON DELETE CASCADE,
  log_date    DATE NOT NULL,
  completed   BOOLEAN NOT NULL DEFAULT FALSE,
  updated_at  TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (goal_id, log_date)
);

CREATE TABLE IF NOT EXISTS spirit_items (
  id          TEXT PRIMARY KEY,
  title       TEXT NOT NULL,
  date_key    DATE,
  category    TEXT NOT NULL DEFAULT 'General',
  position    INTEGER NOT NULL DEFAULT 0,
  is_active   BOOLEAN NOT NULL DEFAULT TRUE,
  created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at  TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS spirit_goal_logs (
  id          TEXT PRIMARY KEY,
  goal_id     TEXT NOT NULL REFERENCES spirit_items(id) ON DELETE CASCADE,
  log_date    DATE NOT NULL,
  completed   BOOLEAN NOT NULL DEFAULT FALSE,
  updated_at  TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (goal_id, log_date)
);

CREATE INDEX IF NOT EXISTS idx_body_daily_metrics_updated
  ON body_daily_metrics (updated_at DESC);

CREATE INDEX IF NOT EXISTS idx_mind_daily_goals_date_key
  ON mind_daily_goals (date_key DESC);

CREATE INDEX IF NOT EXISTS idx_spirit_items_date_key
  ON spirit_items (date_key DESC);

CREATE INDEX IF NOT EXISTS idx_mind_goal_logs_date
  ON mind_goal_logs (log_date DESC);

CREATE INDEX IF NOT EXISTS idx_spirit_goal_logs_date
  ON spirit_goal_logs (log_date DESC);
