-- Phase de test : les codes de connexion sont notés au lieu d'être envoyés par SMS.
-- Activer dans Authentication, Hooks, Send SMS : Postgres, public.warugal_dev_sms.
-- À désactiver avant l'ouverture au public.
create table app.otp_log (
  id bigint generated always as identity primary key,
  phone text not null,
  otp text not null,
  created_at timestamptz not null default now()
);
alter table app.otp_log enable row level security;

create or replace function public.warugal_dev_sms(event jsonb)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into app.otp_log (phone, otp)
  values (event->'user'->>'phone', event->'sms'->>'otp');
  -- Les codes expirent vite : inutile de les garder.
  delete from app.otp_log where created_at < now() - interval '1 day';
  raise log 'Warugal code % pour +%', event->'sms'->>'otp', event->'user'->>'phone';
end;
$$;

revoke execute on function public.warugal_dev_sms(jsonb) from public, anon, authenticated;
grant execute on function public.warugal_dev_sms(jsonb) to supabase_auth_admin;
