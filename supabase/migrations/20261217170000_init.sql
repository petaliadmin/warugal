-- Warugal : schéma initial.
--
-- Les tables vivent dans le schéma `app`, que l'API automatique de Supabase
-- n'expose pas. Seul le backend NestJS y accède ; RLS est activé sans aucune
-- politique, pour que tout autre accès soit refusé même en cas d'erreur.

create schema if not exists app;

create type app.gender as enum ('woman', 'man');
create type app.marital_status as enum ('never', 'divorced', 'widowed', 'married');
create type app.marriage_delay as enum ('asap', 'within_year', 'one_or_two_years');
create type app.practice as enum ('five_prayers', 'most_prayers', 'learning');
create type app.decision as enum ('pass', 'interest');
create type app.stage as enum ('exchange', 'families', 'engaged');
create type app.photo_state as enum ('requested', 'shown', 'hidden');
create type app.report_reason as enum ('money', 'words', 'fake', 'pressure', 'other');

create table app.members (
  id uuid primary key references auth.users (id) on delete cascade,
  first_name text not null check (char_length(first_name) between 1 and 24),
  birth_year smallint not null check (birth_year between 1900 and 2100),
  gender app.gender not null,
  marital_status app.marital_status not null,
  marriage_delay app.marriage_delay not null,
  language text not null default 'fr' check (language in ('fr', 'en')),
  occupation text check (char_length(occupation) <= 80),
  quote text check (char_length(quote) <= 300),
  practice app.practice,
  children smallint check (children between 0 and 20),
  open_to_polygamy boolean,
  family_informed boolean,
  -- La photo est visible par défaut ; floue seulement si le membre le choisit.
  blur_photo boolean not null default false,
  discreet_alerts boolean not null default true,
  hide_presence boolean not null default true,
  paused boolean not null default false,
  identity_verified_at timestamptz,
  is_demo boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  last_seen_at timestamptz not null default now()
);
create index members_search on app.members (gender, marriage_delay, last_seen_at desc)
  where not paused;

-- Les profils du jour. Une personne n'est proposée qu'une fois.
create table app.daily_proposals (
  member_id uuid not null references app.members (id) on delete cascade,
  day date not null,
  position smallint not null check (position between 1 and 3),
  profile_id uuid not null references app.members (id) on delete cascade,
  decision app.decision,
  decided_at timestamptz,
  primary key (member_id, day, position),
  unique (member_id, profile_id),
  check (member_id <> profile_id)
);
create index daily_proposals_profile on app.daily_proposals (profile_id);

create table app.interests (
  from_id uuid not null references app.members (id) on delete cascade,
  to_id uuid not null references app.members (id) on delete cascade,
  created_at timestamptz not null default now(),
  expires_at timestamptz not null default now() + interval '7 days',
  primary key (from_id, to_id),
  check (from_id <> to_id)
);
create index interests_to on app.interests (to_id, expires_at);

create table app.exchanges (
  id uuid primary key default gen_random_uuid(),
  woman_id uuid not null references app.members (id) on delete cascade,
  man_id uuid not null references app.members (id) on delete cascade,
  stage app.stage not null default 'exchange',
  started_at timestamptz not null default now(),
  ends_at timestamptz not null default now() + interval '30 days',
  extended boolean not null default false,
  closed_at timestamptz,
  closed_by uuid references app.members (id) on delete set null,
  farewell text check (char_length(farewell) <= 500)
);
create unique index exchanges_open_pair on app.exchanges (woman_id, man_id)
  where closed_at is null;
create index exchanges_man on app.exchanges (man_id) where closed_at is null;

create table app.messages (
  id bigint generated always as identity primary key,
  exchange_id uuid not null references app.exchanges (id) on delete cascade,
  sender_id uuid not null references app.members (id) on delete cascade,
  -- Choisi par le téléphone : renvoyer après une coupure ne crée pas de doublon.
  client_id uuid not null,
  body text not null check (char_length(body) between 1 and 1000),
  created_at timestamptz not null default now(),
  unique (sender_id, client_id)
);
create index messages_exchange on app.messages (exchange_id, id);

create table app.reads (
  exchange_id uuid not null references app.exchanges (id) on delete cascade,
  member_id uuid not null references app.members (id) on delete cascade,
  last_message_id bigint not null default 0,
  primary key (exchange_id, member_id)
);
create index reads_member on app.reads (member_id);

-- Accord sur chaque étape suivante. L'étape avance quand les deux ont dit oui.
create table app.stage_consents (
  exchange_id uuid not null references app.exchanges (id) on delete cascade,
  member_id uuid not null references app.members (id) on delete cascade,
  stage app.stage not null,
  created_at timestamptz not null default now(),
  primary key (exchange_id, member_id, stage)
);
create index stage_consents_member on app.stage_consents (member_id);

-- Photo floutée : seul son propriétaire la montre, une personne à la fois.
create table app.photo_grants (
  owner_id uuid not null references app.members (id) on delete cascade,
  viewer_id uuid not null references app.members (id) on delete cascade,
  state app.photo_state not null,
  updated_at timestamptz not null default now(),
  primary key (owner_id, viewer_id)
);
create index photo_grants_viewer on app.photo_grants (viewer_id);

create table app.reports (
  id bigint generated always as identity primary key,
  reporter_id uuid references app.members (id) on delete set null,
  reported_id uuid references app.members (id) on delete set null,
  reason app.report_reason not null,
  details text check (char_length(details) <= 1000),
  created_at timestamptz not null default now(),
  handled_at timestamptz
);
create index reports_reported on app.reports (reported_id);
create index reports_reporter on app.reports (reporter_id);

do $$
declare t record;
begin
  for t in select tablename from pg_tables where schemaname = 'app' loop
    execute format('alter table app.%I enable row level security', t.tablename);
  end loop;
end $$;

revoke all on schema app from public;
do $$
declare r text;
begin
  foreach r in array array['anon', 'authenticated'] loop
    if exists (select from pg_roles where rolname = r) then
      execute format('revoke all on schema app from %I', r);
      execute format('revoke all on all tables in schema app from %I', r);
    end if;
  end loop;
end $$;
