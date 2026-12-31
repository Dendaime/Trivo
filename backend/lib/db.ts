import { neon } from '@neondatabase/serverless';

export function getSql() {
  const url = process.env.DATABASE_URL ?? process.env.POSTGRES_URL;
  if (!url) {
    throw new Error(
      'Missing DATABASE_URL (or POSTGRES_URL) environment variable in Vercel.',
    );
  }
  return neon(url);
}
