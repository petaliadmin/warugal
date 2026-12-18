import assert from 'node:assert/strict';
import { test } from 'node:test';
import { readConfig } from '../src/config.js';

const supabase = {
  DATABASE_URL: 'postgres://x',
  SUPABASE_URL: 'https://x.supabase.co/',
  SUPABASE_PUBLISHABLE_KEY: 'p',
};

test('une variable absente arrête le démarrage', () => {
  assert.throws(() => readConfig({}), /DATABASE_URL/);
  assert.throws(() => readConfig({ DATABASE_URL: 'postgres://x' }), /SUPABASE_URL/);
  assert.equal(readConfig(supabase).supabaseUrl, 'https://x.supabase.co');
});

test('la connexion sans SMS est interdite en production', () => {
  assert.throws(() => readConfig({ ...supabase, NODE_ENV: 'production', AUTH_MODE: 'local' }), /interdit/);
  // Profils de démonstration complaisants : permis pendant les tests.
  assert.equal(readConfig({ ...supabase, NODE_ENV: 'production', DEMO_PARTNERS: 'true' }).demoPartners, true);
  assert.equal(readConfig({ ...supabase, NODE_ENV: 'production' }).requireIdentity, true);
});
