import crypto from 'node:crypto';
import type { VercelRequest, VercelResponse } from '@vercel/node';
import { getSql } from '../../lib/db';
import {
  FITIA_AUTHORIZE_URL,
  FITIA_CONNECTION_ID,
  FITIA_MCP_URL,
  generatePkcePair,
  registerFitiaClient,
  resolveCallbackUrl,
} from '../../lib/fitia_mcp';

/**
 * GET /api/fitia/connect
 * Starts OAuth 2.1 Dynamic Client Registration + PKCE (S256) against
 * the official Fitia MCP server (https://mcp.fitia.app/mcp).
 */
export default async function handler(req: VercelRequest, res: VercelResponse) {
  if (req.method !== 'GET') {
    return res.status(405).json({ ok: false, error: 'Method not allowed' });
  }

  try {
    const redirectUri = resolveCallbackUrl(req);
    const { verifier, challenge } = generatePkcePair();
    const state = crypto.randomBytes(16).toString('base64url');

    const { client_id: clientId, client_secret: clientSecret } =
      await registerFitiaClient(redirectUri);

    const sql = getSql();
    await sql`
      INSERT INTO fitia_connections (
        id, client_id, client_secret, redirect_uri, oauth_state, code_verifier, updated_at
      )
      VALUES (
        ${FITIA_CONNECTION_ID}, ${clientId}, ${clientSecret}, ${redirectUri}, ${state}, ${verifier}, NOW()
      )
      ON CONFLICT (id) DO UPDATE SET
        client_id = EXCLUDED.client_id,
        client_secret = EXCLUDED.client_secret,
        redirect_uri = EXCLUDED.redirect_uri,
        oauth_state = EXCLUDED.oauth_state,
        code_verifier = EXCLUDED.code_verifier,
        updated_at = NOW()
    `;

    const authUrl = new URL(FITIA_AUTHORIZE_URL);
    authUrl.searchParams.set('response_type', 'code');
    authUrl.searchParams.set('client_id', clientId);
    authUrl.searchParams.set('redirect_uri', redirectUri);
    authUrl.searchParams.set('state', state);
    authUrl.searchParams.set('code_challenge', challenge);
    authUrl.searchParams.set('code_challenge_method', 'S256');
    authUrl.searchParams.set('resource', FITIA_MCP_URL);

    return res.redirect(302, authUrl.toString());
  } catch (err) {
    return res.status(500).json({
      ok: false,
      error:
        err instanceof Error
          ? err.message
          : 'No se pudo iniciar la conexión con Fitia MCP',
    });
  }
}
