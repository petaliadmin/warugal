import assert from 'node:assert/strict';
import { test } from 'node:test';
import { readConfig } from '../src/config.js';

const supabase = {
  DATABASE_URL: 'postgres://x',
  SUPABASE_URL: 'https://x.supabase.co/',
  SUPABASE_PUBLISHABLE_KEY: 'p',
  SUPABASE_SECRET_KEY: 's',
};

test('une variable absente arrête le démarrage', () => {
  assert.throws(() => readConfig({}), /DATABASE_URL/);
  assert.throws(() => readConfig({ DATABASE_URL: 'postgres://x' }), /SUPABASE_URL/);
  assert.equal(readConfig(supabase).supabaseUrl, 'https://x.supabase.co');
});

test('les facilités de développement sont interdites en production', () => {
  for (const extra of [{ AUTH_MODE: 'local' }, { DEMO_PARTNERS: 'true' }]) {
    assert.throws(() => readConfig({ ...supabase, NODE_ENV: 'production', ...extra }), /interdits/);
  }
  assert.equal(readConfig({ ...supabase, NODE_ENV: 'production' }).requireIdentity, true);
});
