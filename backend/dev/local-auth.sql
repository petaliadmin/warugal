-- Rôles que Supabase crée lui-même, pour que les migrations passent telles quelles.
do $$
declare r text;
begin
  foreach r in array array['anon', 'authenticated', 'supabase_auth_admin'] loop
    if not exists (select from pg_roles where rolname = r) then
      execute format('create role %I nologin', r);
    end if;
  end loop;
end $$;

-- Remplace, en local et dans les tests, la partie de Supabase Auth dont le
-- schéma dépend. Ne jamais exécuter sur un projet Supabase.
create schema if not exists auth;
create table if not exists auth.users (
  id uuid primary key default gen_random_uuid(),
  aud text,
  role text,
  phone text unique
);
