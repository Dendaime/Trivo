-- Migration 002: Simplify spirit_items to match mind_daily_goals and add spirit_goal_logs
-- Run this once in Neon SQL Editor for existing databases.

DROP TABLE IF EXISTS spirit_goal_logs;
DROP TABLE IF EXISTS spirit_items;

CREATE TABLE spirit_items (
  id          TEXT PRIMARY KEY,
  title       TEXT NOT NULL,
  category    TEXT NOT NULL DEFAULT 'General',
  position    INTEGER NOT NULL DEFAULT 0,
  is_active   BOOLEAN NOT NULL DEFAULT TRUE,
  created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at  TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE spirit_goal_logs (
  id          TEXT PRIMARY KEY,
  goal_id     TEXT NOT NULL REFERENCES spirit_items(id) ON DELETE CASCADE,
  log_date    DATE NOT NULL,
  completed   BOOLEAN NOT NULL DEFAULT FALSE,
  updated_at  TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (goal_id, log_date)
);

CREATE INDEX IF NOT EXISTS idx_spirit_goal_logs_date
  ON spirit_goal_logs (log_date DESC);
