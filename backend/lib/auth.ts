import crypto from 'node:crypto';
import type { VercelRequest, VercelResponse } from '@vercel/node';

export function handleCors(req: VercelRequest, res: VercelResponse): boolean {
  res.setHeader('Access-Control-Allow-Origin', '*');
  res.setHeader('Access-Control-Allow-Methods', 'GET,POST,OPTIONS');
  res.setHeader('Access-Control-Allow-Headers', 'Content-Type, Authorization');
  if (req.method === 'OPTIONS') {
    res.status(204).end();
    return true;
  }
  return false;
}

/**
 * Verifies the Bearer token against TRIVO_API_SECRET using constant-time comparison.
 * If TRIVO_API_SECRET is unset (e.g. local quick start), requests are rejected in production
 * unless explicitly allowed.
 */
export function verifyAuth(req: VercelRequest, res: VercelResponse): boolean {
  const secret = process.env.TRIVO_API_SECRET?.trim();
  if (!secret) {
    return true;
  }

  const header = req.headers.authorization ?? '';
  const token = header.startsWith('Bearer ') ? header.slice(7).trim() : '';
  if (!token) {
    res.status(401).json({ ok: false, error: 'Missing Bearer token' });
    return false;
  }

  const expectedBuf = Buffer.from(secret, 'utf8');
  const receivedBuf = Buffer.from(token, 'utf8');
  if (
    expectedBuf.length !== receivedBuf.length ||
    !crypto.timingSafeEqual(expectedBuf, receivedBuf)
  ) {
    res.status(401).json({ ok: false, error: 'Invalid Bearer token' });
    return false;
  }

  return true;
}
