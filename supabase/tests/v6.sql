-- Transactional RLS simulation: no actual files, rows rolled back.
begin;
create temporary table v6_fixture as select gen_random_uuid() as a,gen_random_uuid() as b,gen_random_uuid() as outsider,gen_random_uuid() as h,gen_random_uuid() as chore,gen_random_uuid() as done,gen_random_uuid() as pending;
grant select on pg_temp.v6_fixture to authenticated,anon;
create function pg_temp.v6_assert(ok boolean, label text) returns void language plpgsql as $$begin if ok is distinct from true then raise exception 'FAIL: %', label; end if;end$$;
do $$ declare f record;begin
 select * into f from pg_temp.v6_fixture;
 insert into auth.users(id) values(f.a),(f.b),(f.outsider);
 insert into public.households(id,name,owner_id) values(f.h,'Proof RLS test',f.a);
 insert into public.household_members(household_id,user_id,display_name) values(f.h,f.b,'B');
 insert into public.chores(id,household_id,title,difficulty,frequency) values(f.chore,f.h,'Proof test',10,'daily');
 insert into public.assignments(id,chore_id,household_id,user_id,due_at,scheduled_due_at,base_points,completed_at) values
 (f.done,f.chore,f.h,f.a,now(),now(),10,now()),
 (f.pending,f.chore,f.h,f.a,now()+interval '1 day',now()+interval '1 day',10,null);
end$$;
set local role authenticated;
do $$ declare f record; affected int; begin
 select * into f from pg_temp.v6_fixture;
 perform set_config('request.jwt.claim.sub',f.a::text,true);
 insert into storage.objects(bucket_id,name,owner_id) values('equify-proofs',f.done::text||'/proof.jpg',f.a::text);
 perform pg_temp.v6_assert((select count(*)=1 from storage.objects where bucket_id='equify-proofs' and name=f.done::text||'/proof.jpg'),'own completed assignment uploaded');
 begin insert into storage.objects(bucket_id,name,owner_id) values('equify-proofs',f.pending::text||'/proof.jpg',f.a::text); raise exception 'Pending allowed'; exception when insufficient_privilege then null; end;
 begin insert into storage.objects(bucket_id,name,owner_id) values('equify-proofs','wrong/path.jpg',f.a::text); raise exception 'Invalid path allowed'; exception when insufficient_privilege then null; end;
 perform set_config('request.jwt.claim.sub',f.b::text,true);
 perform pg_temp.v6_assert((select count(*)=1 from storage.objects where bucket_id='equify-proofs' and name=f.done::text||'/proof.jpg'),'member can read');
 update storage.objects set metadata='{}'::jsonb where bucket_id='equify-proofs' and name=f.done::text||'/proof.jpg';
 get diagnostics affected=row_count;
 perform pg_temp.v6_assert(affected=0,'member cannot overwrite');
 perform set_config('request.jwt.claim.sub',f.outsider::text,true);
 perform pg_temp.v6_assert((select count(*)=0 from storage.objects where bucket_id='equify-proofs' and name=f.done::text||'/proof.jpg'),'outsider cannot see');
 perform set_config('request.jwt.claim.sub',f.a::text,true);
 update storage.objects set metadata='{}'::jsonb where bucket_id='equify-proofs' and name=f.done::text||'/proof.jpg';
 get diagnostics affected=row_count;
 perform pg_temp.v6_assert(affected=1,'owner can replace');
end$$;
reset role;
-- Direct DELETE on storage metadata is blocked by managed Storage; verify the
-- matching delete policy exists (actual removal must be tested through Storage API).
select pg_temp.v6_assert(exists(select 1 from pg_policies where schemaname='storage' and tablename='objects'
 and policyname='equify_proof_delete' and cmd='DELETE' and qual like '%auth.uid()%'),'delete policy owner scoped');
select pg_temp.v6_assert((select not public and file_size_limit=2097152 and allowed_mime_types=array['image/jpeg'] from storage.buckets where id='equify-proofs'),'private bucket JPEG and 2MB restriction');
rollback;
select 'PASS: private bucket, author write, membership read, outsider denied' as result;
