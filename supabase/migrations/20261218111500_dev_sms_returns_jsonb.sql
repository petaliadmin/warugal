-- Le tableau de bord Supabase ne propose que les fonctions (event jsonb) returns jsonb,
-- et Supabase Auth attend une réponse jsonb ({} = succès).
drop function if exists public.warugal_dev_sms(jsonb);

create function public.warugal_dev_sms(event jsonb)
returns jsonb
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
  return '{}'::jsonb;
end;
$$;

revoke execute on function public.warugal_dev_sms(jsonb) from public, anon, authenticated;
grant execute on function public.warugal_dev_sms(jsonb) to supabase_auth_admin;
