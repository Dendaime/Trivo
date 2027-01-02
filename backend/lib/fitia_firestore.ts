const FIRESTORE_BASE =
  'https://firestore.googleapis.com/v1/projects/fitia-27c84/databases/(default)/documents';
const DEFAULT_FITIA_FIREBASE_KEY = 'AIzaSyDuydfUsIFGRZttSiB3mEy0yBwAnnAa2yA';

export interface FitiaFirestoreSummary {
  calories_consumed: number;
  calories_goal: number | null;
  protein_g: number | null;
  protein_goal_g: number | null;
  carbs_g: number | null;
  carbs_goal_g: number | null;
  fat_g: number | null;
  fat_goal_g: number | null;
}

/**
 * Exchanges a long-lived Fitia Firebase refresh_token for a fresh ID token (~1h TTL).
 * Allows Vercel to stay connected to Fitia indefinitely without manual token pasting.
 */
export async function refreshFitiaIdToken(
  refreshToken: string,
  firebaseKey = process.env.FITIA_FIREBASE_KEY?.trim() ||
    DEFAULT_FITIA_FIREBASE_KEY,
): Promise<{ idToken: string; uid: string }> {
  const res = await fetch(
    `https://securetoken.googleapis.com/v1/token?key=${encodeURIComponent(firebaseKey)}`,
    {
      method: 'POST',
      headers: {
        'Content-Type': 'application/x-www-form-urlencoded',
        Accept: 'application/json',
      },
      body: new URLSearchParams({
        grant_type: 'refresh_token',
        refresh_token: refreshToken.trim(),
      }).toString(),
    },
  );

  if (!res.ok) {
    const body = await res.text();
    throw new Error(
      `No se pudo renovar FITIA_REFRESH_TOKEN (${res.status}): ${body}`,
    );
  }

  const data = (await res.json()) as { id_token?: string; user_id?: string };
  if (!data.id_token || !data.user_id) {
    throw new Error('Firebase no devolvió id_token/user_id al renovar Fitia.');
  }

  return { idToken: data.id_token, uid: data.user_id };
}

function decodeFirestoreValue(v: any): any {
  if (!v || typeof v !== 'object') return null;
  if (v.mapValue?.fields) {
    return decodeFirestoreFields(v.mapValue.fields);
  }
  if (Array.isArray(v.arrayValue?.values)) {
    return v.arrayValue.values.map(decodeFirestoreValue);
  }
  if (typeof v.integerValue === 'string' && /^-?\d+$/.test(v.integerValue)) {
    return Number(v.integerValue);
  }
  return v.doubleValue ?? v.stringValue ?? v.booleanValue ?? v.timestampValue ?? null;
}

function decodeFirestoreFields(fields: Record<string, any>): Record<string, any> {
  const out: Record<string, any> = {};
  for (const [k, v] of Object.entries(fields)) {
    out[k] = decodeFirestoreValue(v);
  }
  return out;
}

function num(value: unknown): number | null {
  if (typeof value === 'number' && Number.isFinite(value) && value >= 0) {
    return value;
  }
  if (typeof value === 'string') {
    const parsed = Number(value.trim());
    if (Number.isFinite(parsed) && parsed >= 0) return parsed;
  }
  return null;
}

export function extractUidFromJwt(idToken: string): string | null {
  const parts = idToken.split('.');
  if (parts.length !== 3) return null;
  try {
    const payload = JSON.parse(
      Buffer.from(parts[1], 'base64url').toString('utf8'),
    ) as { user_id?: string; sub?: string };
    return payload.user_id ?? payload.sub ?? null;
  } catch {
    return null;
  }
}

/**
 * Converts YYYY-MM-DD -> DD-MM-YYYY as used in Fitia's Firestore dailyRecords paths.
 */
export function toFitiaStorageDate(isoDate: string): string {
  return isoDate.split('-').reverse().join('-');
}

/**
 * Reads a single day's nutrition summary directly from Fitia's Firebase Firestore
 * using the user's Fitia Firebase ID token (from `crafter-station/fitia-cli`).
 */
export async function fetchFitiaDailyFromFirestore(
  idToken: string,
  isoDate: string,
  explicitUid?: string,
): Promise<FitiaFirestoreSummary> {
  const cleanToken = idToken.trim().replace(/^Bearer\s+/i, '');
  const uid = explicitUid?.trim() || extractUidFromJwt(cleanToken);
  if (!uid) {
    throw new Error('No se pudo obtener el UID desde FITIA_TOKEN.');
  }

  const storageDate = toFitiaStorageDate(isoDate);
  const url = `${FIRESTORE_BASE}/Usuarios/${encodeURIComponent(uid)}/dailyRecords/${storageDate}`;

  const res = await fetch(url, {
    headers: {
      Authorization: `Bearer ${cleanToken}`,
      Accept: 'application/json',
    },
  });

  if (res.status === 401 || res.status === 403) {
    throw new Error(
      'FITIA_TOKEN venció o no es válido. Renová tu token con fitia-cli y actualizalo en Vercel.',
    );
  }
  if (res.status === 404) {
    return {
      calories_consumed: 0,
      calories_goal: null,
      protein_g: null,
      protein_goal_g: null,
      carbs_g: null,
      carbs_goal_g: null,
      fat_g: null,
      fat_goal_g: null,
    };
  }
  if (!res.ok) {
    const body = await res.text();
    throw new Error(`Fitia Firestore HTTP ${res.status}: ${body}`);
  }

  const doc = (await res.json()) as { fields?: Record<string, any> };
  const decoded = decodeFirestoreFields(doc.fields ?? {});
  const progress = (decoded.mealProgress as Record<string, any>) ?? {};

  const targetCalories = num(progress.targetCalories);
  const targetProteins = num(progress.targetProteins);
  const targetCarbs = num(progress.targetCarbs);
  const targetFats = num(progress.targetFats);

  // Sum eaten meal items when available, falling back to cached consumed fields.
  let sumCalories = 0;
  let sumProtein = 0;
  let sumCarbs = 0;
  let sumFat = 0;
  let hasItemTotals = false;

  const meals = progress.meals;
  if (meals && typeof meals === 'object') {
    for (const rawMeal of Object.values(meals as Record<string, any>)) {
      const items = rawMeal?.mealItems;
      if (!items || typeof items !== 'object') continue;
      for (const item of Object.values(items as Record<string, any>)) {
        if (item?.isEaten !== true) continue;
        const c = num(item.calories);
        const p = num(item.proteins);
        const cb = num(item.carbs);
        const f = num(item.fats);
        if (c !== null) {
          sumCalories += c;
          hasItemTotals = true;
        }
        if (p !== null) sumProtein += p;
        if (cb !== null) sumCarbs += cb;
        if (f !== null) sumFat += f;
      }
    }
  }

  const cachedCalories = num(progress.consumedCalories ?? decoded.consumedCalories);
  const cachedProtein = num(progress.consumedProteins);
  const cachedCarbs = num(progress.consumedCarbs);
  const cachedFat = num(progress.consumedFats);

  return {
    calories_consumed: Math.round(
      cachedCalories !== null && cachedCalories > 0
        ? cachedCalories
        : hasItemTotals
          ? sumCalories
          : 0,
    ),
    calories_goal: targetCalories !== null ? Math.round(targetCalories) : null,
    protein_g:
      cachedProtein !== null
        ? Math.round(cachedProtein * 10) / 10
        : hasItemTotals
          ? Math.round(sumProtein * 10) / 10
          : null,
    protein_goal_g:
      targetProteins !== null ? Math.round(targetProteins * 10) / 10 : null,
    carbs_g:
      cachedCarbs !== null
        ? Math.round(cachedCarbs * 10) / 10
        : hasItemTotals
          ? Math.round(sumCarbs * 10) / 10
          : null,
    carbs_goal_g:
      targetCarbs !== null ? Math.round(targetCarbs * 10) / 10 : null,
    fat_g:
      cachedFat !== null
        ? Math.round(cachedFat * 10) / 10
        : hasItemTotals
          ? Math.round(sumFat * 10) / 10
          : null,
    fat_goal_g: targetFats !== null ? Math.round(targetFats * 10) / 10 : null,
  };
}
