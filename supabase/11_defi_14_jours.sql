-- Equify V15 : défi commun de 14 jours, objectif 100 points.
-- A appliquer après les migrations existantes, sur un projet de test d'abord.
begin;

create table if not exists public.equify_challenge_rests (
  household_id uuid not null,
  user_id uuid not null,
  cycle_start date not null,
  activated_at timestamptz not null default now(),
  primary key (household_id,user_id,cycle_start),
  foreign key (household_id,user_id)
    references public.household_members(household_id,user_id) on delete cascade
);
alter table public.equify_challenge_rests enable row level security;
revoke all on public.equify_challenge_rests from public,anon,authenticated;
-- Aucun accès direct : lecture et activation uniquement via les RPC ci-dessous.

create or replace function equify_private.challenge_cycle(d date)
returns date language sql immutable strict set search_path='' as $$
  select d - ((((d - date '2026-01-05') % 14) + 14) % 14)
$$;

create or replace function equify_private.challenge_rest_protects(h uuid,u uuid,d date)
returns boolean language sql stable security definer set search_path='' as $$
  select exists (
    select 1 from public.equify_challenge_rests r
    where r.household_id=h and r.user_id=u
      and r.cycle_start=equify_private.challenge_cycle((now() at time zone 'Africa/Algiers')::date)
      and d < r.cycle_start + 14
  )
$$;

-- Les scores sont calculés à la lecture sur la date de validation.
-- Rien n'est supprimé : le classement historique reste disponible.
create or replace function public.equify_challenge_scores(h uuid)
returns table(user_id uuid,display_name text,points bigint,resting boolean,
              cycle_start date,cycle_end date,days_remaining integer)
language plpgsql stable security definer set search_path='' as $$
declare today date := (now() at time zone 'Africa/Algiers')::date;
        first_day date := equify_private.challenge_cycle(today);
begin
  if not equify_private.is_member(h) then
    raise exception 'Accès refusé' using errcode='42501';
  end if;
  return query
  select m.user_id,m.display_name,
         coalesce((select sum(a.points) from public.assignments a
           where a.household_id=h and a.user_id=m.user_id
           and a.completed_at >= (first_day::timestamp at time zone 'Africa/Algiers')
           and a.completed_at < ((first_day+14)::timestamp at time zone 'Africa/Algiers')),0)::bigint,
         equify_private.challenge_rest_protects(h,m.user_id,today),
         first_day,first_day+14,(first_day+14)-today
  from public.household_members m where m.household_id=h
  order by 3 desc,m.display_name,m.user_id;
end $$;

-- Un pass repos ne peut être activé que par son bénéficiaire authentifié.
-- Les corvées non terminées qui tombent avant la fin du cycle (retards inclus)
-- sont réattribuées par le serveur, dans la même transaction.
create or replace function public.equify_activate_rest(h uuid)
returns integer language plpgsql security definer set search_path='' as $$
declare
  actor uuid := auth.uid();
  today date := (now() at time zone 'Africa/Algiers')::date;
  first_day date := equify_private.challenge_cycle(today);
  end_at timestamptz := ((first_day+14)::timestamp at time zone 'Africa/Algiers');
  score bigint;
  task record;
  chosen uuid;
  moved integer := 0;
begin
  if actor is null or not exists(select 1 from public.household_members m
      where m.household_id=h and m.user_id=actor) then
    raise exception 'Accès refusé' using errcode='42501';
  end if;
  perform pg_advisory_xact_lock(hashtextextended(h::text,0));
  if exists(select 1 from public.equify_challenge_rests r where r.household_id=h
            and r.user_id=actor and r.cycle_start=first_day) then
    return 0;
  end if;
  select coalesce(sum(a.points),0) into score from public.assignments a
    where a.household_id=h and a.user_id=actor
      and a.completed_at >= (first_day::timestamp at time zone 'Africa/Algiers')
      and a.completed_at < end_at;
  if score < 100 then raise exception 'Il faut atteindre 100 points.'; end if;

  insert into public.equify_challenge_rests(household_id,user_id,cycle_start)
    values(h,actor,first_day);
  for task in select a.id,a.due_at from public.assignments a
      where a.household_id=h and a.user_id=actor and a.completed_at is null
        and a.due_at < end_at order by a.id for update loop
    select m.user_id into chosen from public.household_members m
      where m.household_id=h and m.user_id<>actor
        and (m.absent_until is null or m.absent_until <
          greatest(today,(task.due_at at time zone 'Africa/Algiers')::date))
        and not equify_private.challenge_rest_protects(h,m.user_id,
          (task.due_at at time zone 'Africa/Algiers')::date)
      order by (select coalesce(sum(a.base_points),0) from public.assignments a
                 where a.household_id=h and a.user_id=m.user_id
                   and a.completed_at is null and a.due_at<end_at),m.user_id
      limit 1;
    if chosen is null then
      raise exception 'Aucun membre disponible pour reprendre toutes les corvées. Repos non activé.';
    end if;
    update public.assignment_requests set status='rejected',decided_at=now()
      where assignment_id=task.id and status='pending';
    update public.assignments set user_id=chosen where id=task.id;
    moved:=moved+1;
  end loop;
  return moved;
end $$;

-- Protection contre les transferts, échanges et insertions pendant un repos.
-- Le verrou est également utilisé par le planificateur et l'activation ;
-- une transaction concurrente peut être annulée et devra être réessayée.
create or replace function equify_private.guard_challenge_rest()
returns trigger language plpgsql security definer set search_path='' as $$
begin
  if new.completed_at is null then
    perform pg_advisory_xact_lock(hashtextextended(new.household_id::text,0));
    if equify_private.challenge_rest_protects(new.household_id,new.user_id,
        (new.due_at at time zone 'Africa/Algiers')::date) then
      raise exception 'Ce membre est en repos jusqu’au prochain cycle.';
    end if;
  end if;
  return new;
end $$;
drop trigger if exists equify_guard_challenge_rest on public.assignments;
create trigger equify_guard_challenge_rest before insert or update of user_id,due_at
on public.assignments for each row execute function equify_private.guard_challenge_rest();

-- Même planificateur V15, mais exclut les membres en repos.
CREATE OR REPLACE FUNCTION equify_private.plan_week_core(h uuid, w date)
 RETURNS integer
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare ch record; d int; due timestamptz; chosen uuid; last_user uuid; total int:=0; maxd int;
begin

 if w is null or extract(isodow from w)<>1 or w<(now() at time zone 'Africa/Algiers')::date-7 or w>(now() at time zone 'Africa/Algiers')::date+60 then raise exception 'Choisir un lundi proche'; end if;
 perform pg_advisory_xact_lock(hashtextextended(h::text,0));
 for ch in select * from public.chores where household_id=h and active order by difficulty desc,id loop
  if ch.frequency='once' and exists(select 1 from public.assignments where chore_id=ch.id) then continue; end if;
  maxd:=case when ch.frequency='daily' then 6 else 0 end;
  for d in 0..maxd loop
   due:=((w+(case when ch.frequency='daily' then d else 6 end))+time '22:00') at time zone 'Africa/Algiers';
   if exists(select 1 from public.assignments where chore_id=ch.id and scheduled_due_at=due) then continue; end if;
   select user_id into last_user from public.assignments where chore_id=ch.id and due_at<due order by due_at desc limit 1;
   select m.user_id into chosen from public.household_members m where m.household_id=h and (m.absent_until is null or m.absent_until < (due at time zone 'Africa/Algiers')::date)
   and not equify_private.challenge_rest_protects(h,m.user_id,(due at time zone 'Africa/Algiers')::date)
   order by (select coalesce(sum(a.base_points),0) from public.assignments a where a.household_id=h and a.user_id=m.user_id and a.due_at>=(w::timestamp at time zone 'Africa/Algiers')-interval '4 weeks' and a.due_at<(w::timestamp at time zone 'Africa/Algiers')+interval '7 days'), (m.user_id=last_user) asc nulls first,random() limit 1;
   if chosen is not null then
    insert into public.assignments(chore_id,household_id,user_id,due_at,scheduled_due_at,base_points) values(ch.id,h,chosen,due,due,ch.difficulty) on conflict(chore_id,scheduled_due_at) do nothing;
    if found then total:=total+1; end if;
   end if;
  end loop;
 end loop; return total;
end $function$
;

revoke all on function equify_private.challenge_cycle(date),
  equify_private.challenge_rest_protects(uuid,uuid,date),
  equify_private.guard_challenge_rest(),
  equify_private.plan_week_core(uuid,date) from public,anon,authenticated;
revoke all on function public.equify_challenge_scores(uuid),
  public.equify_activate_rest(uuid) from public,anon,authenticated;
grant execute on function public.equify_challenge_scores(uuid),
  public.equify_activate_rest(uuid) to authenticated;
commit;
