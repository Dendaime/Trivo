-- Scope Mente and Espíritu items strictly to a specific calendar day
-- so every day is independent of past and future days.

ALTER TABLE mind_daily_goals
  ADD COLUMN IF NOT EXISTS date_key DATE;

UPDATE mind_daily_goals
SET date_key = created_at::date
WHERE date_key IS NULL;

ALTER TABLE spirit_items
  ADD COLUMN IF NOT EXISTS date_key DATE;

UPDATE spirit_items
SET date_key = created_at::date
WHERE date_key IS NULL;

CREATE INDEX IF NOT EXISTS idx_mind_daily_goals_date_key
  ON mind_daily_goals (date_key DESC);

CREATE INDEX IF NOT EXISTS idx_spirit_items_date_key
  ON spirit_items (date_key DESC);
