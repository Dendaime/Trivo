import crypto from 'node:crypto';
import type { VercelRequest, VercelResponse } from '@vercel/node';

export interface TrivoSessionPayload {
  sub: string;
  email: string;
  name: string;
  exp: number;
}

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

function getSessionSecret(): string {
  return (
    process.env.TRIVO_SESSION_SECRET?.trim() ||
    process.env.TRIVO_API_SECRET?.trim() ||
    ''
  );
}

/**
 * Signs a stateless HMAC-SHA256 session token (30-day default TTL)
 * issued after verifying a Google Sign-In ID token.
 */
export function signSessionToken(
  payload: Omit<TrivoSessionPayload, 'exp'>,
  ttlSeconds = 60 * 60 * 24 * 30,
): string {
  const secret = getSessionSecret();
  if (!secret) {
    throw new Error(
      'Missing TRIVO_SESSION_SECRET (or TRIVO_API_SECRET) in Vercel environment variables.',
    );
  }
  const fullPayload: TrivoSessionPayload = {
    ...payload,
    exp: Math.floor(Date.now() / 1000) + ttlSeconds,
  };
  const encoded = Buffer.from(JSON.stringify(fullPayload), 'utf8').toString(
    'base64url',
  );
  const sig = crypto
    .createHmac('sha256', secret)
    .update(encoded)
    .digest('base64url');
  return `${encoded}.${sig}`;
}

export function verifySessionToken(token: string): TrivoSessionPayload | null {
  const secret = getSessionSecret();
  if (!secret) return null;
  const parts = token.split('.');
  if (parts.length !== 2) return null;
  const [encoded, sig] = parts;
  if (!encoded || !sig) return null;

  const expectedSig = crypto
    .createHmac('sha256', secret)
    .update(encoded)
    .digest('base64url');

  const expectedBuf = Buffer.from(expectedSig, 'utf8');
  const receivedBuf = Buffer.from(sig, 'utf8');
  if (
    expectedBuf.length !== receivedBuf.length ||
    !crypto.timingSafeEqual(expectedBuf, receivedBuf)
  ) {
    return null;
  }

  try {
    const decoded = JSON.parse(
      Buffer.from(encoded, 'base64url').toString('utf8'),
    ) as TrivoSessionPayload;
    if (!decoded.exp || decoded.exp < Math.floor(Date.now() / 1000)) {
      return null;
    }
    return decoded;
  } catch {
    return null;
  }
}

/**
 * Verifies the Bearer token against EITHER:
 * 1. A valid signed Google Sign-In session token, OR
 * 2. The optional static TRIVO_API_SECRET.
 */
export function verifyAuth(req: VercelRequest, res: VercelResponse): boolean {
  const staticSecret = process.env.TRIVO_API_SECRET?.trim();
  const sessionSecret = getSessionSecret();

  if (!staticSecret && !sessionSecret) {
    return true;
  }

  const header = req.headers.authorization ?? '';
  const token = header.startsWith('Bearer ') ? header.slice(7).trim() : '';
  if (!token) {
    res.status(401).json({ ok: false, error: 'Missing Bearer token' });
    return false;
  }

  // 1. Check signed Google session token
  if (verifySessionToken(token)) {
    return true;
  }

  // 2. Fallback to static API secret
  if (staticSecret) {
    const expectedBuf = Buffer.from(staticSecret, 'utf8');
    const receivedBuf = Buffer.from(token, 'utf8');
    if (
      expectedBuf.length === receivedBuf.length &&
      crypto.timingSafeEqual(expectedBuf, receivedBuf)
    ) {
      return true;
    }
  }

  res.status(401).json({ ok: false, error: 'Invalid or expired session token' });
  return false;
}
