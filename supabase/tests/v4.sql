
-- Run as postgres on development Supabase. Everything rolls back.
begin;
create temporary table eq_v4_fixture as select gen_random_uuid() as owner,gen_random_uuid() as member,gen_random_uuid() as outsider,gen_random_uuid() as home,gen_random_uuid() as other_home,gen_random_uuid() as chore,gen_random_uuid() as other_chore, date_trunc('week',now() at time zone 'Africa/Algiers')::date+7 as w;
grant select on pg_temp.eq_v4_fixture to authenticated;
create function pg_temp.eq_check(ok boolean,label text) returns void language plpgsql as $$begin if ok is distinct from true then raise exception 'Échec: %',label;end if;end$$;
create function pg_temp.eq_actor(who uuid) returns void language plpgsql as $$begin perform set_config('request.jwt.claim.sub',who::text,true); perform set_config('request.jwt.claims',json_build_object('sub',who,'role','authenticated')::text,true);end$$;
do $$ declare f record;begin
select * into f from pg_temp.eq_v4_fixture;
insert into auth.users(id) select unnest(array[f.owner,f.member,f.outsider]);
insert into public.households(id,name,owner_id,auto_plan) values(f.home,'Foyer test',f.owner,true),(f.other_home,'Foyer opt-out',f.outsider,false);
insert into public.household_members(household_id,user_id,display_name,absent_until) values(f.home,f.member,'Member',f.w+7);
insert into public.chores(id,household_id,title,difficulty,frequency) values(f.chore,f.home,'Daily',20,'daily'),(f.other_chore,f.other_home,'Disabled',10,'daily');
perform equify_private.run_auto_plan(f.w);
perform pg_temp.eq_check((select count(*)=7 from public.assignments where household_id=f.home),'sept tâches');
perform pg_temp.eq_check((select count(*)=0 from public.assignments where household_id=f.other_home),'opt-out');
perform pg_temp.eq_check((select count(*)=7 from public.assignments where household_id=f.home and user_id=f.owner),'absence respectée');
perform equify_private.run_auto_plan(f.w);
perform pg_temp.eq_check((select count(*)=7 from public.assignments where household_id=f.home),'pas de doublon');
perform pg_temp.eq_check((select count(*)=7 from public.equify_notifications where household_id=f.home and user_id=f.owner),'notifications uniques');
end$$;
set local role authenticated;
do $$ declare f record;task uuid;req uuid;begin
select * into f from pg_temp.eq_v4_fixture;
perform pg_temp.eq_actor(f.member);
perform pg_temp.eq_check((select count(*)=0 from public.equify_notifications where household_id=f.home),'notifications des autres membres invisibles');
update public.households set auto_plan=false where id=f.home;
perform pg_temp.eq_check((select auto_plan from public.households where id=f.home),'membre non admin ne change pas le réglage');
begin perform equify_private.run_auto_plan(f.w);raise exception 'Runner accessible';exception when insufficient_privilege then null;end;
perform pg_temp.eq_actor(f.owner);
perform pg_temp.eq_check((select count(*)=7 from public.equify_notifications where household_id=f.home),'destinataire voit ses notifications');
update public.equify_notifications set read_at=now() where household_id=f.home;
perform pg_temp.eq_check((select count(*)=0 from public.equify_notifications where household_id=f.home and read_at is null),'marquer tout lu');
begin update public.equify_notifications set title='fake' where household_id=f.home;raise exception 'Titre modifiable';exception when insufficient_privilege then null;end;
select id into task from public.assignments where household_id=f.home order by due_at limit 1;
req:=public.equify_request(task,'swap',f.member,null);
perform pg_temp.eq_actor(f.member);
perform pg_temp.eq_check((select count(*)=1 from public.equify_notifications where household_id=f.home and kind='request'),'transfert notifié au destinataire');
perform public.equify_decide(req,false);
perform pg_temp.eq_actor(f.owner);
perform pg_temp.eq_check((select count(*)=1 from public.equify_notifications where household_id=f.home and kind='decision' and read_at is null),'réponse notifiée');
update public.households set auto_plan=false where id=f.home;
perform pg_temp.eq_check((select not auto_plan from public.households where id=f.home),'administrateur peut désactiver');
perform pg_temp.eq_actor(f.outsider);
perform pg_temp.eq_check((select count(*)=0 from public.equify_notifications where household_id=f.home),'isolation interfoyers');
end$$;
reset role;
select pg_temp.eq_check(not has_table_privilege('anon','public.equify_notifications','select') and not has_table_privilege('authenticated','public.equify_notifications','insert'),'grants minimaux');
rollback;
select 'PASS: opt-in, absence, idempotence, notifications, lecture et RLS' as result;

