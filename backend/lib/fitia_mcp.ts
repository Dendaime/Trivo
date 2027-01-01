import crypto from 'node:crypto';
import type { VercelRequest } from '@vercel/node';
import { getSql } from './db';

export const FITIA_MCP_URL = 'https://mcp.fitia.app/mcp';
export const FITIA_REGISTER_URL = 'https://mcp.fitia.app/register';
export const FITIA_AUTHORIZE_URL = 'https://mcp.fitia.app/authorize';
export const FITIA_TOKEN_URL = 'https://mcp.fitia.app/token';
export const FITIA_CONNECTION_ID = 'default';

export interface FitiaConnectionRow {
  id: string;
  client_id: string;
  client_secret: string | null;
  redirect_uri: string;
  oauth_state: string | null;
  code_verifier: string | null;
  access_token: string | null;
  refresh_token: string | null;
  expires_at: string | Date | null;
}

export function resolveCallbackUrl(req: VercelRequest): string {
  const host =
    (req.headers['x-forwarded-host'] as string) ||
    req.headers.host ||
    'trivo-backend.vercel.app';
  const proto = (req.headers['x-forwarded-proto'] as string) || 'https';
  return `${proto}://${host}/api/fitia/callback`;
}

export function generatePkcePair(): { verifier: string; challenge: string } {
  const verifier = crypto.randomBytes(32).toString('base64url');
  const challenge = crypto
    .createHash('sha256')
    .update(verifier)
    .digest('base64url');
  return { verifier, challenge };
}

export async function registerFitiaClient(redirectUri: string): Promise<{
  client_id: string;
  client_secret: string | null;
}> {
  const res = await fetch(FITIA_REGISTER_URL, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json', Accept: 'application/json' },
    body: JSON.stringify({
      client_name: 'Trivo',
      redirect_uris: [redirectUri],
      grant_types: ['authorization_code', 'refresh_token'],
      response_types: ['code'],
      token_endpoint_auth_method: 'none',
    }),
  });
  if (!res.ok) {
    const body = await res.text();
    throw new Error(`Fitia OAuth register failed (${res.status}): ${body}`);
  }
  const data = (await res.json()) as {
    client_id: string;
    client_secret?: string;
  };
  return {
    client_id: data.client_id,
    client_secret: data.client_secret ?? null,
  };
}

export async function refreshFitiaTokenIfNeeded(
  conn: FitiaConnectionRow,
): Promise<string> {
  if (!conn.access_token) {
    throw new Error('Fitia no está conectado todavía.');
  }

  const expiresMs = conn.expires_at ? new Date(conn.expires_at).getTime() : 0;
  const stillValid = expiresMs === 0 || expiresMs - Date.now() > 60_000;
  if (stillValid) {
    return conn.access_token;
  }

  if (!conn.refresh_token) {
    throw new Error(
      'La sesión de Fitia expiró. Volvé a conectar Fitia desde Trivo.',
    );
  }

  const params = new URLSearchParams({
    grant_type: 'refresh_token',
    refresh_token: conn.refresh_token,
    client_id: conn.client_id,
  });
  if (conn.client_secret) {
    params.set('client_secret', conn.client_secret);
  }

  const res = await fetch(FITIA_TOKEN_URL, {
    method: 'POST',
    headers: {
      'Content-Type': 'application/x-www-form-urlencoded',
      Accept: 'application/json',
    },
    body: params.toString(),
  });
  if (!res.ok) {
    const text = await res.text();
    throw new Error(`Fitia token refresh failed (${res.status}): ${text}`);
  }

  const tokenData = (await res.json()) as {
    access_token: string;
    refresh_token?: string;
    expires_in?: number;
  };
  const nextExpires = tokenData.expires_in
    ? new Date(Date.now() + tokenData.expires_in * 1000).toISOString()
    : null;

  const sql = getSql();
  await sql`
    UPDATE fitia_connections
    SET access_token = ${tokenData.access_token},
        refresh_token = ${tokenData.refresh_token ?? conn.refresh_token},
        expires_at = ${nextExpires},
        updated_at = NOW()
    WHERE id = ${conn.id}
  `;

  return tokenData.access_token;
}

interface McpRpcResponse {
  result?: Record<string, unknown>;
  error?: { code?: number; message?: string };
}

async function callFitiaMcp(
  accessToken: string,
  method: string,
  params: Record<string, unknown>,
  sessionId?: string | null,
): Promise<{ data: McpRpcResponse; sessionId: string | null }> {
  const headers: Record<string, string> = {
    'Content-Type': 'application/json',
    Accept: 'application/json, text/event-stream',
    Authorization: `Bearer ${accessToken}`,
  };
  if (sessionId) {
    headers['Mcp-Session-Id'] = sessionId;
  }

  const res = await fetch(FITIA_MCP_URL, {
    method: 'POST',
    headers,
    body: JSON.stringify({
      jsonrpc: '2.0',
      id: Date.now(),
      method,
      params,
    }),
  });

  if (!res.ok) {
    const text = await res.text();
    throw new Error(`Fitia MCP HTTP ${res.status}: ${text}`);
  }

  const nextSession = res.headers.get('mcp-session-id') ?? sessionId ?? null;
  const contentType = res.headers.get('content-type') ?? '';
  const rawBody = await res.text();

  if (contentType.includes('text/event-stream')) {
    const dataLine = rawBody
      .split('\n')
      .find((line) => line.startsWith('data: '));
    const jsonText = dataLine ? dataLine.slice(6).trim() : '{}';
    return { data: JSON.parse(jsonText) as McpRpcResponse, sessionId: nextSession };
  }

  return { data: JSON.parse(rawBody) as McpRpcResponse, sessionId: nextSession };
}

function findNumber(
  obj: Record<string, unknown>,
  keys: string[],
): number | null {
  for (const k of keys) {
    const val = obj[k];
    if (typeof val === 'number' && Number.isFinite(val)) return val;
    if (typeof val === 'string') {
      const parsed = Number(val.replace(/,/g, '').trim());
      if (Number.isFinite(parsed)) return parsed;
    }
  }
  return null;
}

export interface ParsedFitiaSummary {
  calories_consumed: number;
  calories_goal: number | null;
  protein_g: number | null;
  protein_goal_g: number | null;
  carbs_g: number | null;
  carbs_goal_g: number | null;
  fat_g: number | null;
  fat_goal_g: number | null;
  raw_tool_name: string;
}

/**
 * Calls the official Fitia MCP server to discover and invoke the daily summary/diary tool,
 * returning normalized calorie & macro totals for Trivo.
 */
export async function fetchFitiaDailyFromMcp(
  accessToken: string,
  dateKey: string,
): Promise<ParsedFitiaSummary> {
  const initRes = await callFitiaMcp(accessToken, 'initialize', {
    protocolVersion: '2025-03-26',
    capabilities: {},
    clientInfo: { name: 'Trivo', version: '1.0.0' },
  });
  const sid = initRes.sessionId;

  const listRes = await callFitiaMcp(accessToken, 'tools/list', {}, sid);
  const tools =
    (listRes.data.result?.tools as Array<{ name: string; description?: string }>) ??
    [];

  const preferred =
    tools.find((t) => /summary|daily|day|macro|calorie/i.test(t.name)) ??
    tools.find((t) => /diary|log|meal/i.test(t.name)) ??
    tools[0];

  if (!preferred) {
    throw new Error('Fitia MCP no devolvió herramientas disponibles.');
  }

  const callRes = await callFitiaMcp(
    accessToken,
    'tools/call',
    {
      name: preferred.name,
      arguments: { date: dateKey },
    },
    sid,
  );

  if (callRes.data.error) {
    throw new Error(callRes.data.error.message ?? 'Fitia MCP tool error');
  }

  const content =
    (callRes.data.result?.content as Array<{ type: string; text?: string }>) ??
    [];
  const textPayload = content.find((c) => c.type === 'text' && c.text)?.text ?? '';

  let parsed: Record<string, unknown> = {};
  try {
    parsed = JSON.parse(textPayload) as Record<string, unknown>;
  } catch {
    // Some MCP tools return structuredContent directly
    parsed =
      (callRes.data.result?.structuredContent as Record<string, unknown>) ?? {};
  }

  const root =
    (parsed.summary as Record<string, unknown>) ??
    (parsed.data as Record<string, unknown>) ??
    parsed;
  const consumedObj = (root.consumed as Record<string, unknown>) ?? root;
  const goalObj =
    (root.goal as Record<string, unknown>) ??
    (root.goals as Record<string, unknown>) ??
    (root.target as Record<string, unknown>) ??
    root;

  const consumedKcal =
    findNumber(consumedObj, ['calories', 'calories_consumed', 'kcal', 'energy']) ??
    0;
  const goalKcal = findNumber(goalObj, [
    'calories_goal',
    'calorie_goal',
    'target_calories',
    'goal_calories',
    'calories',
    'kcal',
  ]);

  return {
    calories_consumed: Math.round(consumedKcal),
    calories_goal: goalKcal != null ? Math.round(goalKcal) : null,
    protein_g: findNumber(consumedObj, ['protein', 'protein_g', 'proteins']),
    protein_goal_g: findNumber(goalObj, [
      'protein_goal',
      'protein_goal_g',
      'target_protein',
      'protein',
    ]),
    carbs_g: findNumber(consumedObj, ['carbs', 'carbs_g', 'carbohydrates']),
    carbs_goal_g: findNumber(goalObj, [
      'carbs_goal',
      'carbs_goal_g',
      'target_carbs',
      'carbs',
    ]),
    fat_g: findNumber(consumedObj, ['fat', 'fat_g', 'fats']),
    fat_goal_g: findNumber(goalObj, [
      'fat_goal',
      'fat_goal_g',
      'target_fat',
      'fat',
    ]),
    raw_tool_name: preferred.name,
  };
}
