-- Migration 004: Add fitia_connections table for official Fitia MCP OAuth 2.1 + PKCE
-- Safe to run on an existing Neon database.

CREATE TABLE IF NOT EXISTS fitia_connections (
  id              TEXT PRIMARY KEY,
  client_id       TEXT NOT NULL,
  client_secret   TEXT,
  redirect_uri    TEXT NOT NULL,
  oauth_state     TEXT,
  code_verifier   TEXT,
  access_token    TEXT,
  refresh_token   TEXT,
  expires_at      TIMESTAMPTZ,
  updated_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
