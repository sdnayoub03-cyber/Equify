begin;
create temporary table v5fixture as select gen_random_uuid() a, gen_random_uuid() b, gen_random_uuid() h, gen_random_uuid() ia, gen_random_uuid() ib;
grant select on pg_temp.v5fixture to authenticated;
create function pg_temp.chk(ok boolean,label text) returns void language plpgsql as $$begin if ok is distinct from true then raise exception 'FAIL: %',label;end if;end$$;
do $$ declare f record;begin
 select * into f from pg_temp.v5fixture;
 insert into auth.users(id) values(f.a),(f.b);
 insert into public.households(id,name,owner_id) values(f.h,'Push test',f.a);
 insert into public.household_members(household_id,user_id,display_name) values(f.h,f.b,'B');
end$$;
set local role authenticated;
do $$ declare f record;begin
 select * into f from pg_temp.v5fixture;
 perform set_config('request.jwt.claim.sub',f.a::text,true);
 insert into public.equify_push_devices(user_id,installation_id,token) values(f.a,f.ia,'test-alpha-token-0000000000000');
 perform pg_temp.chk((select count(*)=1 from public.equify_push_devices),'self registration');
 begin insert into public.equify_push_devices(user_id,installation_id,token) values(f.b,f.ib,'test-beta-token-0000000000000');raise exception 'RLS bypass';exception when insufficient_privilege then null;end;
 perform set_config('request.jwt.claim.sub',f.b::text,true);
 perform pg_temp.chk((select count(*)=0 from public.equify_push_devices),'other tokens private');
 insert into public.equify_push_devices(user_id,installation_id,token) values(f.b,f.ib,'test-beta-token-0000000000000');
 begin perform public.equify_claim_push();raise exception 'Claim accessible';exception when insufficient_privilege then null;end;
end$$;
reset role;
do $$ declare f record; j record; begin
 select * into f from pg_temp.v5fixture;
 perform equify_private.notify(f.h,f.a,'assignment','Test','Private');
 perform pg_temp.chk((select count(*)=1 from equify_private.push_queue where user_id=f.a),'one job for recipient');
 perform pg_temp.chk((select count(*)=0 from equify_private.push_queue where user_id=f.b),'no other recipient job');
 select * into j from public.equify_claim_push() where token='test-alpha-token-0000000000000';
 perform pg_temp.chk(j.job_id is not null,'claim works');
 perform public.equify_finish_push(j.job_id,j.lease,j.token,'sent');
 perform pg_temp.chk((select status='sent' from equify_private.push_queue where id=j.job_id),'delivery recorded');
 delete from public.equify_push_devices where user_id=f.a;
 perform pg_temp.chk((select count(*)=0 from equify_private.push_queue where user_id=f.a),'unregister clears jobs');
end$$;
rollback;
select 'PASS: registrations, RLS, queue, lease, delivery, revocation' as result;
