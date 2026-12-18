-- Photos de profil et messages vocaux.
--
-- Les fichiers sont gardés dans Postgres, derrière l'API : aucune clé de
-- stockage à distribuer, et chaque lecture passe par les règles de visibilité.
-- Ils sont petits (photo WebP ≈ 60 Ko, vocal AAC 24 kbit/s ≈ 180 Ko par minute).
-- Pour passer à un stockage objet plus tard, seule la classe MediaStore change.

create type app.media_kind as enum ('photo', 'voice');

create table app.media (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references app.members (id) on delete cascade,
  kind app.media_kind not null,
  mime text not null,
  -- Photo : version nette. Vocal : le son.
  content bytea not null check (octet_length(content) <= 1572864),
  -- Photo : version floutée, seule envoyée tant que la personne ne l'a pas montrée.
  preview bytea check (octet_length(preview) <= 65536),
  seconds smallint check (seconds between 1 and 120),
  created_at timestamptz not null default now(),
  check ((kind = 'photo') = (preview is not null)),
  check ((kind = 'voice') = (seconds is not null))
);
create index media_owner on app.media (owner_id);
alter table app.media enable row level security;

alter table app.members
  add column photo_id uuid references app.media (id) on delete set null;

-- Un message est écrit ou vocal.
alter table app.messages
  add column voice_id uuid references app.media (id) on delete set null,
  alter column body drop not null,
  add constraint messages_text_or_voice check (body is not null or voice_id is not null);
create index messages_voice on app.messages (voice_id) where voice_id is not null;

-- Jetons des téléphones pour les notifications.
create table app.devices (
  token text primary key check (char_length(token) between 20 and 4096),
  member_id uuid not null references app.members (id) on delete cascade,
  platform text not null check (platform in ('android', 'ios')),
  updated_at timestamptz not null default now()
);
create index devices_member on app.devices (member_id);
alter table app.devices enable row level security;

-- Comme les autres tables : rien n'est lisible sans passer par l'API.
do $$
declare r text;
begin
  foreach r in array array['anon', 'authenticated'] loop
    if exists (select from pg_roles where rolname = r) then
      execute format('revoke all on app.media, app.devices from %I', r);
    end if;
  end loop;
end $$;
