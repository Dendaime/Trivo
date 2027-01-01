import type { VercelRequest, VercelResponse } from '@vercel/node';
import { getSql } from '../../lib/db';
import {
  FITIA_CONNECTION_ID,
  FITIA_TOKEN_URL,
  type FitiaConnectionRow,
} from '../../lib/fitia_mcp';

/**
 * GET /api/fitia/callback?code=...&state=...
 * Exchanges the authorization code from Fitia MCP for access_token + refresh_token
 * and stores them securely in Postgres.
 */
export default async function handler(req: VercelRequest, res: VercelResponse) {
  const code = typeof req.query.code === 'string' ? req.query.code : '';
  const state = typeof req.query.state === 'string' ? req.query.state : '';

  if (!code || !state) {
    return res.status(400).send('Faltan parámetros code o state de Fitia.');
  }

  try {
    const sql = getSql();
    const rows = (await sql`
      SELECT * FROM fitia_connections WHERE id = ${FITIA_CONNECTION_ID} LIMIT 1
    `) as unknown as FitiaConnectionRow[];

    if (rows.length === 0) {
      return res
        .status(400)
        .send('No hay una sesión OAuth activa para Fitia. Volvé a intentarlo desde Trivo.');
    }

    const conn = rows[0];
    if (!conn.oauth_state || conn.oauth_state !== state || !conn.code_verifier) {
      return res.status(401).send('Estado OAuth inválido. Volvé a intentar desde Trivo.');
    }

    const params = new URLSearchParams({
      grant_type: 'authorization_code',
      code,
      redirect_uri: conn.redirect_uri,
      client_id: conn.client_id,
      code_verifier: conn.code_verifier,
    });
    if (conn.client_secret) {
      params.set('client_secret', conn.client_secret);
    }

    const tokenRes = await fetch(FITIA_TOKEN_URL, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/x-www-form-urlencoded',
        Accept: 'application/json',
      },
      body: params.toString(),
    });

    if (!tokenRes.ok) {
      const errText = await tokenRes.text();
      return res
        .status(502)
        .send(`Error al intercambiar el token con Fitia (${tokenRes.status}): ${errText}`);
    }

    const tokenData = (await tokenRes.json()) as {
      access_token: string;
      refresh_token?: string;
      expires_in?: number;
    };

    const expiresAt = tokenData.expires_in
      ? new Date(Date.now() + tokenData.expires_in * 1000).toISOString()
      : null;

    await sql`
      UPDATE fitia_connections
      SET access_token = ${tokenData.access_token},
          refresh_token = ${tokenData.refresh_token ?? conn.refresh_token},
          expires_at = ${expiresAt},
          oauth_state = NULL,
          code_verifier = NULL,
          updated_at = NOW()
      WHERE id = ${FITIA_CONNECTION_ID}
    `;

    res.setHeader('Content-Type', 'text/html; charset=utf-8');
    return res.status(200).send(`
      <!doctype html>
      <html lang="es">
      <head>
        <meta charset="utf-8" />
        <meta name="viewport" content="width=device-width, initial-scale=1" />
        <title>Fitia conectado · Trivo</title>
        <style>
          body { font-family: -apple-system, BlinkMacSystemFont, sans-serif; background: #0B0E14; color: #F8FAFC; display: flex; align-items: center; justify-content: center; min-height: 100vh; margin: 0; padding: 24px; text-align: center; }
          .card { background: #141923; border: 1px solid #2B3445; border-radius: 20px; padding: 32px 24px; max-width: 360px; }
          h1 { margin: 0 0 10px; font-size: 22px; }
          p { margin: 0; color: #94A3B8; line-height: 1.5; }
        </style>
      </head>
      <body>
        <div class="card">
          <h1>¡Fitia conectado!</h1>
          <p>Ya podés volver a <strong>Trivo</strong> y deslizar hacia abajo en Cuerpo para ver tus calorías y metas del día.</p>
        </div>
      </body>
      </html>
    `);
  } catch (err) {
    return res
      .status(500)
      .send(err instanceof Error ? err.message : 'Error en callback de Fitia');
  }
}
