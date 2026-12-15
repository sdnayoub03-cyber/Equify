-- À exécuter avec le rôle postgres dans un projet de développement Supabase.
-- Les identités et les opérations de cet essai sont annulées ensemble à la fin.
begin;
create temporary table eq_v3_fixture as select
  gen_random_uuid() as alice, gen_random_uuid() as sam, gen_random_uuid() as ines, gen_random_uuid() as outsider,
  gen_random_uuid() as home, gen_random_uuid() as other_home,
  gen_random_uuid() as dishes, gen_random_uuid() as plants, gen_random_uuid() as outside_chore,
  gen_random_uuid() as first_task, gen_random_uuid() as second_task, gen_random_uuid() as outside_task,
  null::uuid as offer, null::uuid as transfer;
grant select,update on pg_temp.eq_v3_fixture to authenticated;
create function pg_temp.check_it(ok boolean, test_name text) returns void language plpgsql as $$
begin if ok is distinct from true then raise exception 'Échec du test « % »', test_name; end if; end $$;
create function pg_temp.actor(who uuid) returns void language plpgsql as $$
begin
  perform set_config('request.jwt.claim.sub',who::text,true);
  perform set_config('request.jwt.claims',json_build_object('sub',who,'role','authenticated')::text,true);
end $$;
do $$ declare f record; begin
  select * into f from pg_temp.eq_v3_fixture;
  insert into auth.users(id) select unnest(array[f.alice,f.sam,f.ines,f.outsider]);
  insert into public.households(id,name,owner_id) values (f.home,'Foyer de vérification',f.alice),(f.other_home,'Second foyer',f.outsider);
  insert into public.household_members(household_id,user_id,display_name) values (f.home,f.sam,'Sam'),(f.home,f.ines,'Inès');
  insert into public.chores(id,household_id,title,difficulty) values
    (f.dishes,f.home,'Vaisselle',10),(f.plants,f.home,'Plantes',20),(f.outside_chore,f.other_home,'Tâche du second foyer',10);
  insert into public.assignments(id,chore_id,household_id,user_id,due_at,scheduled_due_at,base_points) values
    (f.first_task,f.dishes,f.home,f.alice,'2030-01-10 21:00Z','2030-01-10 21:00Z',10),
    (f.second_task,f.plants,f.home,f.sam,'2030-01-11 21:00Z','2030-01-11 21:00Z',20),
    (f.outside_task,f.outside_chore,f.other_home,f.outsider,'2030-01-10 21:00Z','2030-01-10 21:00Z',10);
end $$;
set local role authenticated;
do $$ declare f record; x uuid; y uuid; state text; begin
  select * into f from pg_temp.eq_v3_fixture;
  perform pg_temp.actor(f.alice);
  begin perform public.equify_offer_exchange(f.first_task,f.outside_task); raise exception 'Échange entre foyers autorisé'; exception when insufficient_privilege then null; end;
  x := public.equify_offer_exchange(f.first_task,f.second_task);
  perform pg_temp.check_it(x = public.equify_offer_exchange(f.first_task,f.second_task),'double envoi');
  perform pg_temp.check_it((select user_id=f.alice from public.assignments where id=f.first_task),'aucun transfert avant accord');
  begin perform public.equify_reply_exchange(x,'accept'); raise exception 'Auto-acceptation autorisée'; exception when insufficient_privilege then null; end;
  begin perform public.equify_request(f.first_task,'swap',f.sam,null); raise exception 'Conflit avec un transfert en attente'; exception when object_not_in_prerequisite_state then null; end;
  perform pg_temp.actor(f.ines);
  perform pg_temp.check_it((select count(*)=0 from public.chore_exchanges where id=x),'échange privé entre les deux membres');
  begin perform public.equify_reply_exchange(x,'accept'); raise exception 'Réponse d’un tiers autorisée'; exception when insufficient_privilege then null; end;
  perform pg_temp.actor(f.sam);
  begin perform public.equify_offer_exchange(f.second_task,f.first_task); raise exception 'Offre inverse concurrente autorisée'; exception when object_not_in_prerequisite_state then null; end;
  begin perform public.equify_reply_exchange(x,'cancel'); raise exception 'Annulation par destinataire autorisée'; exception when insufficient_privilege then null; end;
  state:=public.equify_reply_exchange(x,'decline'); perform pg_temp.check_it(state='declined','refus');
  perform pg_temp.check_it((select user_id=f.sam from public.assignments where id=f.second_task),'refus conserve les propriétaires');
  perform pg_temp.actor(f.alice);
  x:=public.equify_offer_exchange(f.first_task,f.second_task);
  perform pg_temp.check_it(public.equify_reply_exchange(x,'cancel')='cancelled','retrait par auteur');
  y:=public.equify_request(f.first_task,'swap',f.sam,null);
  begin perform public.equify_offer_exchange(f.first_task,f.second_task); raise exception 'Échange permis malgré un transfert'; exception when object_not_in_prerequisite_state then null; end;
  perform pg_temp.actor(f.sam); perform public.equify_decide(y,false);
  perform pg_temp.actor(f.alice); x:=public.equify_offer_exchange(f.first_task,f.second_task);
  perform pg_temp.actor(f.sam); perform public.equify_member(f.home,'Sam',date '2030-01-10');
  perform pg_temp.check_it(public.equify_reply_exchange(x,'accept')='obsolete','absence à la date de la corvée reçue');
  perform public.equify_member(f.home,'Sam',null);
  perform pg_temp.actor(f.alice); x:=public.equify_offer_exchange(f.first_task,f.second_task);
  perform pg_temp.actor(f.sam);
  perform pg_temp.check_it(public.equify_reply_exchange(x,'accept')='accepted','accord du destinataire');
  perform pg_temp.check_it(public.equify_reply_exchange(x,'accept')='accepted','double acceptation');
  perform pg_temp.check_it((select user_id=f.sam and base_points=10 and due_at='2030-01-10 21:00Z'::timestamptz from public.assignments where id=f.first_task)
       and (select user_id=f.alice and base_points=20 and due_at='2030-01-11 21:00Z'::timestamptz from public.assignments where id=f.second_task),'permutation des deux tâches, points et dates conservés');
  x:=public.equify_offer_exchange(f.first_task,f.second_task);
  perform pg_temp.actor(f.alice); perform public.equify_complete(f.second_task);
  perform pg_temp.check_it(public.equify_reply_exchange(x,'accept')='obsolete','validation d’une tâche pendant la demande');
  begin perform public.equify_offer_exchange(f.second_task,f.first_task); raise exception 'Échange d’une corvée terminée autorisé'; exception when object_not_in_prerequisite_state then null; end;
end $$;
reset role;
do $$ declare f record; begin
  select * into f from pg_temp.eq_v3_fixture;
  -- 1 001 validations aux mêmes points, avec échéances antérieures à la semaine.
  insert into public.assignments(chore_id,household_id,user_id,due_at,scheduled_due_at,completed_at,base_points)
    select f.dishes,f.home,f.alice,'2029-10-01 12:00Z'::timestamptz + n*interval '1 minute',
           '2029-10-01 12:00Z'::timestamptz + n*interval '1 minute','2030-01-06 23:00Z',10 from generate_series(1,1001) n;
  insert into public.assignments(chore_id,household_id,user_id,due_at,scheduled_due_at,completed_at,base_points) values
    (f.dishes,f.home,f.sam,'2030-01-15 18:00Z','2030-01-15 18:00Z','2030-01-13 22:59:59Z',10),
    (f.dishes,f.home,f.ines,'2030-01-15 19:00Z','2030-01-15 19:00Z','2030-01-13 22:59:59Z',10),
    (f.dishes,f.home,f.sam,'2030-01-15 20:00Z','2030-01-15 20:00Z','2030-01-13 23:00Z',10);
end $$;
set local role authenticated;
do $$ declare f record; begin
  select * into f from pg_temp.eq_v3_fixture; perform pg_temp.actor(f.alice);
  perform pg_temp.check_it((select points=10010 and completed_count=1001 and place=1 from public.equify_week_scores(f.home,'2030-01-07') where user_id=f.alice),'plus de mille validations et échéances anciennes');
  perform pg_temp.check_it((select count(*)=2 from public.equify_week_scores(f.home,'2030-01-07') where points=15 and place=2 and completed_count=1),'ex æquo et dimanche soir');
  perform pg_temp.check_it((select points=15 from public.equify_week_scores(f.home,'2030-01-14') where user_id=f.sam),'minuit du lundi à Alger');
  perform pg_temp.check_it((select count(*)=3 from public.equify_week_scores(f.home,'2030-01-21') where points=0 and completed_count=0 and place=1),'membres sans points');
  begin perform public.equify_week_scores(f.home,'2030-01-08'); raise exception 'Période non alignée acceptée'; exception when invalid_parameter_value then null; end;
  perform pg_temp.actor(f.outsider);
  perform pg_temp.check_it((select count(*)=0 from public.equify_week_scores(f.home,'2030-01-07')),'classement isolé par foyer');
  perform pg_temp.check_it((select count(*)=0 from public.chore_exchanges where household_id=f.home),'historique isolé par foyer');
end $$;
reset role;
select pg_temp.check_it(not has_function_privilege('anon','public.equify_offer_exchange(uuid,uuid)','execute')
 and not has_table_privilege('authenticated','public.chore_exchanges','insert')
 and not has_table_privilege('authenticated','public.chore_exchanges','update'),'droits de modification');
rollback;
