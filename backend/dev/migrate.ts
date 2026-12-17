import { readdir, readFile } from 'node:fs/promises';
import { join } from 'node:path';
import pg from 'pg';

/**
 * Prépare une base locale vide : substitut de Supabase Auth, migrations,
 * membres fictifs. Pour un projet Supabase, utiliser `supabase db push`.
 */
export async function prepareLocal(databaseUrl: string, demo = true): Promise<void> {
  const host = new URL(databaseUrl).hostname;
  if (!['localhost', '127.0.0.1', ''].includes(host)) {
    throw new Error(`Base distante refusée : ${host}`);
  }
  const client = new pg.Client({ connectionString: databaseUrl });
  await client.connect();
  try {
    const root = join(import.meta.dirname, '../..');
    await client.query(await readFile(join(root, 'dev/local-auth.sql'), 'utf8'));
    const { rows } = await client.query("select 1 from pg_namespace where nspname = 'app'");
    if (rows.length === 0) {
      const folder = join(root, '../supabase/migrations');
      for (const file of (await readdir(folder)).sort()) {
        await client.query(await readFile(join(folder, file), 'utf8'));
      }
    }
    if (demo) await client.query(await readFile(join(root, 'dev/demo.sql'), 'utf8'));
  } finally {
    await client.end();
  }
}

if (process.argv[1]?.endsWith('migrate.js')) {
  const url = process.env.DATABASE_URL;
  if (!url) throw new Error('DATABASE_URL manquante');
  await prepareLocal(url);
  console.log('Base locale prête.');
}
