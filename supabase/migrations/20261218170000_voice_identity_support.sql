-- Présentation vocale, vérification d'identité, messages à l'équipe.

-- Pièce d'identité et selfie : jamais servis par /media, lus seulement par
-- la modération, effacés dès la décision prise.
alter type app.media_kind add value if not exists 'identity';

-- Présentation vocale du profil (30 secondes au plus côté application).
alter table app.members
  add column voice_id uuid references app.media (id) on delete set null,
  add column voice_seconds smallint check (voice_seconds between 1 and 60);

create type app.identity_state as enum ('pending', 'approved', 'rejected');

create table app.identity_checks (
  id bigint generated always as identity primary key,
  member_id uuid not null references app.members (id) on delete cascade,
  document_id uuid references app.media (id) on delete set null,
  selfie_id uuid references app.media (id) on delete set null,
  state app.identity_state not null default 'pending',
  created_at timestamptz not null default now(),
  decided_at timestamptz,
  -- Raison d'un refus, montrée au membre (photo floue, pièce illisible…).
  note text check (char_length(note) <= 300)
);
-- Une seule demande en attente par membre.
create unique index identity_checks_pending on app.identity_checks (member_id)
  where state = 'pending';
alter table app.identity_checks enable row level security;

-- Un signalement peut être expliqué par la voix.
alter table app.reports
  add column voice_id uuid references app.media (id) on delete set null;

create table app.support_messages (
  id bigint generated always as identity primary key,
  member_id uuid references app.members (id) on delete set null,
  body text not null check (char_length(body) between 1 and 2000),
  created_at timestamptz not null default now(),
  handled_at timestamptz
);
alter table app.support_messages enable row level security;

do $$
declare r text;
begin
  foreach r in array array['anon', 'authenticated'] loop
    if exists (select from pg_roles where rolname = r) then
      execute format('revoke all on app.identity_checks, app.support_messages from %I', r);
    end if;
  end loop;
end $$;
