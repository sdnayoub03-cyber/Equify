-- All fixture users and households are rolled back; no real account is changed.
begin;
create temporary table v7_fixture as select gen_random_uuid() owner_id,
  gen_random_uuid() member1, gen_random_uuid() member2, gen_random_uuid() member3,
  gen_random_uuid() outsider, gen_random_uuid() home_id;
grant select on pg_temp.v7_fixture to authenticated;
create function pg_temp.v7_actor(who uuid) returns void language plpgsql as $$
begin
  perform set_config('request.jwt.claim.sub', who::text, true);
  perform set_config('request.jwt.claims', json_build_object('sub',who,'role','authenticated')::text,true);
end $$;
create function pg_temp.v7_assert(ok boolean, label text) returns void language plpgsql as $$
begin if ok is distinct from true then raise exception 'FAIL: %', label; end if; end $$;
insert into auth.users(id) select unnest(array[owner_id,member1,member2,member3,outsider]) from pg_temp.v7_fixture;
set local role authenticated;
do $$
declare f record; h uuid; c1 text; c2 text; c3 text; c4 text; extra_home uuid;
begin
  select * into f from pg_temp.v7_fixture;
  perform pg_temp.v7_actor(f.owner_id);
  -- Exact data API flow: no explicit owner, default auth.uid(), RETURNING id.
  insert into public.households(name) values('V7 foyer test') returning id into h;
  perform public.equify_member(h,'Créateur',null);
  perform pg_temp.v7_assert((select count(*)=1 from public.household_members where household_id=h and role='admin' and display_name='Créateur'),'owner added');
  c1:=public.equify_invite(h); c2:=public.equify_invite(h); c3:=public.equify_invite(h);
  perform pg_temp.v7_assert(c1<>c2 and c2<>c3 and c1<>c3,'three distinct invitation codes');
  perform pg_temp.v7_assert((select count(*)=3 from public.household_invites where household_id=h and used_at is null),'owner sees available codes');
  perform pg_temp.v7_actor(f.member1);
  perform pg_temp.v7_assert((select count(*)=0 from public.households where id=h),'private before join');
  perform pg_temp.v7_assert(public.equify_join(c1,'Membre 1')=h,'first guest');
  perform pg_temp.v7_assert((select count(*)=0 from public.household_invites where household_id=h),'non-admin cannot read invites');
  begin perform public.equify_invite(h); raise exception 'unexpected invite permission'; exception when others then
    if sqlerrm='unexpected invite permission' then raise; end if;
  end;
  perform pg_temp.v7_actor(f.member2);
  perform pg_temp.v7_assert(public.equify_join(c1,'Membre 2') is null,'used code rejected');
  perform pg_temp.v7_assert(public.equify_join(c2,'Membre 2')=h,'second guest');
  perform pg_temp.v7_actor(f.member3);
  perform pg_temp.v7_assert(public.equify_join(c3,'Membre 3')=h,'third guest');
  perform pg_temp.v7_assert((select count(*)=4 from public.household_members where household_id=h),'all four members visible to a member');
  -- A new member can also create an independent household.
  insert into public.households(name) values('V7 independent foyer test') returning id into extra_home;
  perform pg_temp.v7_assert((select count(*)=1 from public.household_members where household_id=extra_home and role='admin'),'any member can create home');
  perform pg_temp.v7_actor(f.outsider);
  perform pg_temp.v7_assert((select count(*)=0 from public.households where id=h),'outsiders cannot view home');
  perform pg_temp.v7_assert((select count(*)=0 from public.household_members where household_id=h),'outsiders cannot view members');
  perform pg_temp.v7_actor(f.owner_id);
  c4:=public.equify_invite(h);
  perform pg_temp.v7_actor(f.outsider);
  perform pg_temp.v7_assert(public.equify_join(c4,'Membre 4')=h,'fourth guest allowed');
  perform pg_temp.v7_assert((select count(*)=5 from public.household_members where household_id=h),'five total members supported');
end $$;
reset role;
rollback;
select 'PASS: independent creation, three invitations, five members, one-use codes and private access' as result;
