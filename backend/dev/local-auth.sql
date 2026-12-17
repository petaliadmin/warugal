-- Remplace, en local et dans les tests, la partie de Supabase Auth dont le
-- schéma dépend. Ne jamais exécuter sur un projet Supabase.
create schema if not exists auth;
create table if not exists auth.users (
  id uuid primary key default gen_random_uuid(),
  aud text,
  role text,
  phone text unique
);
