import type { VercelRequest, VercelResponse } from '@vercel/node';
import { handleCors, verifyAuth } from '../lib/auth';
import { getSql } from '../lib/db';

export default async function handler(req: VercelRequest, res: VercelResponse) {
  if (handleCors(req, res)) return;
  if (req.method !== 'GET') {
    return res.status(405).json({ ok: false, error: 'Method not allowed' });
  }
  if (!verifyAuth(req, res)) return;

  let databaseConnected = false;
  try {
    if (process.env.DATABASE_URL || process.env.POSTGRES_URL) {
      const sql = getSql();
      await sql`SELECT 1`;
      databaseConnected = true;
    }
  } catch (err) {
    return res.status(503).json({
      ok: false,
      service: 'trivo-api',
      database: 'error',
      error: err instanceof Error ? err.message : 'Database connection error',
    });
  }

  return res.status(200).json({
    ok: true,
    service: 'trivo-api',
    database: databaseConnected ? 'connected' : 'not_configured',
    timestamp: new Date().toISOString(),
  });
}
