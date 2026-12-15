-- Set up an authenticated worker and keep the random signing key in Vault.
-- Run after 06, and after deploying the updated equify-push function.
create extension if not exists pg_net;
do $$
begin
 if not exists(select 1 from vault.secrets where name='equify_push_signing_key') then
  perform vault.create_secret(encode(extensions.gen_random_bytes(32),'hex'),
   'equify_push_signing_key','Equify short-lived push worker signatures');
 end if;
end $$;
create or replace function public.equify_verify_push_worker(p_timestamp text,p_signature text) returns boolean
language plpgsql security definer set search_path='' as $$
declare expected text;
begin
 if p_timestamp is null or p_timestamp !~ '^[0-9]{10}$' or p_signature is null or p_signature !~ '^[a-f0-9]{64}$' then return false; end if;
 if abs(extract(epoch from clock_timestamp())-p_timestamp::numeric)>180 then return false; end if;
 select encode(extensions.hmac(p_timestamp,decrypted_secret,'sha256'),'hex') into expected
 from vault.decrypted_secrets where name='equify_push_signing_key';
 return coalesce(expected=p_signature,false);
end $$;
revoke all on function public.equify_verify_push_worker(text,text) from public,anon,authenticated;
grant execute on function public.equify_verify_push_worker(text,text) to service_role;
-- This function is only executable by the database job owner.
create or replace function equify_private.dispatch_push(p_project_ref text,p_health boolean default false) returns bigint
language plpgsql security invoker set search_path='' as $$
declare stamp text; sig text; rid bigint;
begin
 if p_project_ref is null or p_project_ref !~ '^[a-z0-9]{20}$' then raise exception 'Invalid project reference'; end if;
 if not p_health and not exists(select 1 from equify_private.push_queue q
 join public.equify_push_devices d using(user_id,installation_id)
 join public.equify_notifications n on n.id=q.notification_id
 where q.status='pending' and q.next_attempt<=now() and q.attempts<6 and q.created_at>now()-interval '24 hours'
 and d.updated_at>now()-interval '60 days' and n.read_at is null) then return null; end if;
 stamp:=floor(extract(epoch from clock_timestamp()))::bigint::text;
 select encode(extensions.hmac(stamp,decrypted_secret,'sha256'),'hex') into sig
 from vault.decrypted_secrets where name='equify_push_signing_key';
 if sig is null then raise exception 'Worker signing key missing'; end if;
 select net.http_post(url:='https://'||p_project_ref||'.supabase.co/functions/v1/equify-push',
 headers:=jsonb_build_object('Content-Type','application/json','x-equify-timestamp',stamp,'x-equify-signature',sig),
 body:=jsonb_build_object('health',p_health),timeout_milliseconds:=120000) into rid;
 return rid;
end $$;
revoke all on function equify_private.dispatch_push(text,boolean) from public,anon,authenticated;
