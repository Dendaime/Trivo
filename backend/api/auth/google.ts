import crypto from 'node:crypto';
import type { VercelRequest, VercelResponse } from '@vercel/node';
import { z } from 'zod';
import { handleCors, signSessionToken } from '../../lib/auth';
import { getSql } from '../../lib/db';

const googleAuthSchema = z.object({
  id_token: z.string().min(10),
});

interface GoogleTokenInfo {
  sub?: string;
  email?: string;
  email_verified?: string;
  name?: string;
  picture?: string;
  aud?: string;
  error_description?: string;
}

/**
 * POST /api/auth/google
 * Verifies a Google Sign-In ID token, upserts the user in Postgres (if configured),
 * and returns a signed Trivo session token valid for 30 days.
 */
export default async function handler(req: VercelRequest, res: VercelResponse) {
  if (handleCors(req, res)) return;
  if (req.method !== 'POST') {
    return res.status(405).json({ ok: false, error: 'Method not allowed' });
  }

  const parsed = googleAuthSchema.safeParse(req.body ?? {});
  if (!parsed.success) {
    return res.status(400).json({ ok: false, error: 'Missing or invalid id_token' });
  }

  try {
    const verifyRes = await fetch(
      `https://oauth2.googleapis.com/tokeninfo?id_token=${encodeURIComponent(parsed.data.id_token)}`,
    );
    const info = (await verifyRes.json()) as GoogleTokenInfo;

    if (!verifyRes.ok || !info.sub || !info.email) {
      return res.status(401).json({
        ok: false,
        error: info.error_description ?? 'Token de Google inválido',
      });
    }

    if (info.email_verified !== 'true') {
      return res.status(401).json({
        ok: false,
        error: 'La cuenta de Google debe tener el email verificado',
      });
    }

    const expectedClientId = process.env.GOOGLE_CLIENT_ID?.trim();
    if (expectedClientId && info.aud !== expectedClientId) {
      return res.status(401).json({
        ok: false,
        error: 'El token de Google no corresponde a este Client ID',
      });
    }

    const userId = `usr_${crypto.createHash('sha256').update(info.sub).digest('hex').slice(0, 24)}`;
    const userName = info.name ?? info.email.split('@')[0];
    const pictureUrl = info.picture ?? '';

    if (process.env.DATABASE_URL || process.env.POSTGRES_URL) {
      const sql = getSql();
      await sql`
        INSERT INTO users (id, google_sub, email, name, picture_url, created_at, last_login_at)
        VALUES (${userId}, ${info.sub}, ${info.email}, ${userName}, ${pictureUrl}, NOW(), NOW())
        ON CONFLICT (google_sub) DO UPDATE SET
          email = EXCLUDED.email,
          name = EXCLUDED.name,
          picture_url = EXCLUDED.picture_url,
          last_login_at = NOW()
      `;
    }

    const sessionToken = signSessionToken({
      sub: userId,
      email: info.email,
      name: userName,
    });

    return res.status(200).json({
      ok: true,
      token: sessionToken,
      user: {
        id: userId,
        email: info.email,
        name: userName,
        picture_url: pictureUrl,
      },
    });
  } catch (err) {
    return res.status(500).json({
      ok: false,
      error: err instanceof Error ? err.message : 'Google Sign-In failed',
    });
  }
}
