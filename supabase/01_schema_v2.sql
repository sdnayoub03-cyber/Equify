-- Equify 0.4, schéma complet pour un projet Supabase neuf. Aucune donnée applicative.
create schema equify_private;
revoke all on schema equify_private from public, anon, authenticated;
grant usage on schema equify_private to authenticated;

create table equify_private.invite_attempts (
  user_id uuid not null,
  window_start timestamp with time zone default now() not null,
  attempts integer default 1 not null,
  constraint invite_attempts_pkey PRIMARY KEY (user_id)
);
alter table equify_private.invite_attempts enable row level security;
revoke all on table equify_private.invite_attempts from public, anon, authenticated;

create table public.assignment_requests (
  id uuid default gen_random_uuid() not null,
  household_id uuid not null,
  assignment_id uuid not null,
  requester_id uuid not null,
  target_user_id uuid,
  proposed_due_at timestamp with time zone,
  kind text not null,
  status text default 'pending'::text not null,
  created_at timestamp with time zone default now() not null,
  decided_at timestamp with time zone,
  constraint assignment_requests_check CHECK ((((kind = 'swap'::text) AND (target_user_id IS NOT NULL) AND (proposed_due_at IS NULL)) OR ((kind = 'postpone'::text) AND (target_user_id IS NULL) AND (proposed_due_at IS NOT NULL)))),
  constraint assignment_requests_kind_check CHECK ((kind = ANY (ARRAY['swap'::text, 'postpone'::text]))),
  constraint assignment_requests_pkey PRIMARY KEY (id),
  constraint assignment_requests_status_check CHECK ((status = ANY (ARRAY['pending'::text, 'accepted'::text, 'rejected'::text])))
);
alter table public.assignment_requests enable row level security;
revoke all on table public.assignment_requests from public, anon, authenticated;

create table public.assignments (
  id uuid default gen_random_uuid() not null,
  chore_id uuid not null,
  household_id uuid not null,
  user_id uuid not null,
  due_at timestamp with time zone not null,
  completed_at timestamp with time zone,
  base_points integer default 10 not null,
  points integer generated always as (CASE
    WHEN (completed_at IS NULL) THEN 0
    ELSE (base_points +
    CASE
        WHEN (completed_at < due_at) THEN 5
        ELSE 0
    END)
END) stored,
  scheduled_due_at timestamp with time zone not null,
  constraint assignments_base_points_check CHECK ((base_points = ANY (ARRAY[10, 20, 30]))),
  constraint assignments_chore_id_due_at_key UNIQUE (chore_id, due_at),
  constraint assignments_pkey PRIMARY KEY (id)
);
alter table public.assignments enable row level security;
revoke all on table public.assignments from public, anon, authenticated;

create table public.chores (
  id uuid default gen_random_uuid() not null,
  household_id uuid not null,
  title text not null,
  difficulty integer not null,
  frequency text default 'weekly'::text not null,
  active boolean default true not null,
  description text default ''::text not null,
  constraint chores_difficulty_check CHECK ((difficulty = ANY (ARRAY[10, 20, 30]))),
  constraint chores_id_household_id_key UNIQUE (id, household_id),
  constraint chores_pkey PRIMARY KEY (id),
  constraint equify_valid_frequency CHECK ((frequency = ANY (ARRAY['once'::text, 'daily'::text, 'weekly'::text]))),
  constraint equify_valid_title CHECK (((length(TRIM(BOTH FROM title)) >= 1) AND (length(TRIM(BOTH FROM title)) <= 120)))
);
alter table public.chores enable row level security;
revoke all on table public.chores from public, anon, authenticated;

create table public.household_invites (
  id uuid default gen_random_uuid() not null,
  household_id uuid not null,
  code text not null,
  created_at timestamp with time zone default now() not null,
  expires_at timestamp with time zone default (now() + '7 days'::interval) not null,
  used_at timestamp with time zone,
  constraint household_invites_code_check CHECK ((code ~ '^[A-Z0-9]{6}$'::text)),
  constraint household_invites_code_key UNIQUE (code),
  constraint household_invites_pkey PRIMARY KEY (id)
);
alter table public.household_invites enable row level security;
revoke all on table public.household_invites from public, anon, authenticated;

create table public.household_members (
  household_id uuid not null,
  user_id uuid not null,
  display_name text not null,
  joined_at timestamp with time zone default now(),
  role text default 'member'::text not null,
  absent_until date,
  constraint household_members_pkey PRIMARY KEY (household_id, user_id),
  constraint household_members_role_check CHECK ((role = ANY (ARRAY['admin'::text, 'member'::text])))
);
alter table public.household_members enable row level security;
revoke all on table public.household_members from public, anon, authenticated;

create table public.households (
  id uuid default gen_random_uuid() not null,
  name text not null,
  owner_id uuid default auth.uid() not null,
  created_at timestamp with time zone default now() not null,
  constraint households_name_check CHECK (((length(name) >= 1) AND (length(name) <= 100))),
  constraint households_pkey PRIMARY KEY (id)
);
alter table public.households enable row level security;
revoke all on table public.households from public, anon, authenticated;

create table public.weekly_rewards (
  household_id uuid not null,
  week_start date not null,
  label text not null,
  constraint weekly_rewards_label_check CHECK (((length(label) >= 1) AND (length(label) <= 200))),
  constraint weekly_rewards_pkey PRIMARY KEY (household_id, week_start)
);
alter table public.weekly_rewards enable row level security;
revoke all on table public.weekly_rewards from public, anon, authenticated;

alter table equify_private.invite_attempts add constraint invite_attempts_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;
alter table public.assignment_requests add constraint assignment_requests_assignment_id_fkey FOREIGN KEY (assignment_id) REFERENCES public.assignments(id) ON DELETE CASCADE;
alter table public.assignment_requests add constraint assignment_requests_household_id_fkey FOREIGN KEY (household_id) REFERENCES public.households(id) ON DELETE CASCADE;
alter table public.assignment_requests add constraint assignment_requests_household_id_target_user_id_fkey FOREIGN KEY (household_id, target_user_id) REFERENCES public.household_members(household_id, user_id);
alter table public.assignment_requests add constraint assignment_requests_requester_id_fkey FOREIGN KEY (requester_id) REFERENCES auth.users(id) ON DELETE CASCADE;
alter table public.assignments add constraint assignments_chore_id_fkey FOREIGN KEY (chore_id) REFERENCES public.chores(id) ON DELETE CASCADE;
alter table public.assignments add constraint assignments_chore_id_household_id_fkey FOREIGN KEY (chore_id, household_id) REFERENCES public.chores(id, household_id) ON DELETE CASCADE;
alter table public.assignments add constraint assignments_household_id_fkey FOREIGN KEY (household_id) REFERENCES public.households(id) ON DELETE CASCADE;
alter table public.assignments add constraint assignments_household_id_user_id_fkey FOREIGN KEY (household_id, user_id) REFERENCES public.household_members(household_id, user_id) ON DELETE CASCADE;
alter table public.chores add constraint chores_household_id_fkey FOREIGN KEY (household_id) REFERENCES public.households(id) ON DELETE CASCADE;
alter table public.household_invites add constraint household_invites_household_id_fkey FOREIGN KEY (household_id) REFERENCES public.households(id) ON DELETE CASCADE;
alter table public.household_members add constraint household_members_household_id_fkey FOREIGN KEY (household_id) REFERENCES public.households(id) ON DELETE CASCADE;
alter table public.household_members add constraint household_members_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;
alter table public.households add constraint households_owner_id_fkey FOREIGN KEY (owner_id) REFERENCES auth.users(id) ON DELETE CASCADE;
alter table public.weekly_rewards add constraint weekly_rewards_household_id_fkey FOREIGN KEY (household_id) REFERENCES public.households(id) ON DELETE CASCADE;

CREATE INDEX equify_assignments_chore_home ON public.assignments USING btree (chore_id, household_id);
CREATE INDEX equify_assignments_household_due ON public.assignments USING btree (household_id, due_at);
CREATE INDEX equify_assignments_member_due ON public.assignments USING btree (household_id, user_id, due_at);
CREATE INDEX equify_chores_home ON public.chores USING btree (household_id);
CREATE INDEX equify_home_owner ON public.households USING btree (owner_id);
CREATE INDEX equify_invite_home ON public.household_invites USING btree (household_id);
CREATE INDEX equify_members_user ON public.household_members USING btree (user_id);
CREATE INDEX equify_requests_assignment ON public.assignment_requests USING btree (assignment_id);
CREATE INDEX equify_requests_home ON public.assignment_requests USING btree (household_id);
CREATE INDEX equify_requests_requester ON public.assignment_requests USING btree (requester_id);
CREATE INDEX equify_requests_target ON public.assignment_requests USING btree (household_id, target_user_id);
CREATE UNIQUE INDEX equify_one_pending_request ON public.assignment_requests USING btree (assignment_id) WHERE (status = 'pending'::text);
CREATE UNIQUE INDEX equify_scheduled_occurrence ON public.assignments USING btree (chore_id, scheduled_due_at);

CREATE OR REPLACE FUNCTION equify_private.add_owner_member()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
 insert into public.household_members(household_id,user_id,display_name,role) values(new.id,new.owner_id,'Administrateur','admin') on conflict do nothing; return new;
end $function$;
revoke all on function equify_private.add_owner_member() from public, anon, authenticated;

CREATE OR REPLACE FUNCTION equify_private.complete_assignment(a uuid)
 RETURNS integer
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare p int;
begin
 update public.assignments set completed_at=coalesce(completed_at,now()) where id=a and user_id=auth.uid() returning points into p;
 if not found then raise exception 'Accès refusé'; end if; return p;
end $function$;
revoke all on function equify_private.complete_assignment(uuid) from public, anon, authenticated;
grant execute on function equify_private.complete_assignment(uuid) to authenticated;

CREATE OR REPLACE FUNCTION equify_private.decide_change(r uuid, accept boolean)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare req public.assignment_requests; a public.assignments;
begin
 select * into req from public.assignment_requests where id=r and status='pending' for update;
 if not found or auth.uid() is null or not (case when req.kind='swap' then req.target_user_id=auth.uid() else equify_private.is_owner(req.household_id) end) then raise exception 'Accès refusé'; end if;
 if accept then
  select * into a from public.assignments where id=req.assignment_id and user_id=req.requester_id and completed_at is null for update;
  if not found then raise exception 'Attribution déjà modifiée'; end if;
  if req.kind='swap' then update public.assignments set user_id=req.target_user_id where id=a.id;
  else update public.assignments set due_at=req.proposed_due_at where id=a.id; end if;
 end if;
 update public.assignment_requests set status=case when accept then 'accepted' else 'rejected' end,decided_at=now() where id=r;
end $function$;
revoke all on function equify_private.decide_change(uuid, boolean) from public, anon, authenticated;
grant execute on function equify_private.decide_change(uuid, boolean) to authenticated;

CREATE OR REPLACE FUNCTION equify_private.is_member(h uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$ select auth.uid() is not null and (exists(select 1 from public.household_members m where m.household_id=h and m.user_id=auth.uid()) or exists(select 1 from public.households f where f.id=h and f.owner_id=auth.uid())) $function$;
revoke all on function equify_private.is_member(uuid) from public, anon, authenticated;
grant execute on function equify_private.is_member(uuid) to authenticated;

CREATE OR REPLACE FUNCTION equify_private.is_owner(h uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$ select auth.uid() is not null and exists(select 1 from public.households f where f.id=h and f.owner_id=auth.uid()) $function$;
revoke all on function equify_private.is_owner(uuid) from public, anon, authenticated;
grant execute on function equify_private.is_owner(uuid) to authenticated;

CREATE OR REPLACE FUNCTION equify_private.join_home(c text, n text)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare inv public.household_invites; uid uuid:=auth.uid(); tries int;
begin
 if uid is null or length(trim(n)) not between 1 and 60 or n is null then raise exception 'Connexion ou nom invalide'; end if;
 insert into equify_private.invite_attempts(user_id) values(uid) on conflict(user_id) do update
 set attempts=case when invite_attempts.window_start<now()-interval '15 minutes' then 1 else invite_attempts.attempts+1 end,
 window_start=case when invite_attempts.window_start<now()-interval '15 minutes' then now() else invite_attempts.window_start end returning attempts into tries;
 if tries>15 then return null; end if;
 select * into inv from public.household_invites where code=upper(trim(c)) and used_at is null and expires_at>now() for update;
 if not found then return null; end if;
 insert into public.household_members(household_id,user_id,display_name) values(inv.household_id,uid,trim(n)) on conflict do nothing;
 update public.household_invites set used_at=now() where id=inv.id; return inv.household_id;
end $function$;
revoke all on function equify_private.join_home(text, text) from public, anon, authenticated;
grant execute on function equify_private.join_home(text, text) to authenticated;

CREATE OR REPLACE FUNCTION equify_private.make_invite(h uuid)
 RETURNS text
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare c text; tries int:=0;
begin
 if not equify_private.is_owner(h) then raise exception 'Accès refusé'; end if;
 loop
  tries:=tries+1;
  select string_agg(substr('ABCDEFGHJKLMNPQRSTUVWXYZ23456789',1+floor(random()*32)::int,1),'') into c from generate_series(1,6);
  begin insert into public.household_invites(household_id,code) values(h,c); return c;
  exception when unique_violation then if tries>=10 then raise; end if; end;
 end loop;
end $function$;
revoke all on function equify_private.make_invite(uuid) from public, anon, authenticated;
grant execute on function equify_private.make_invite(uuid) to authenticated;

CREATE OR REPLACE FUNCTION equify_private.plan_week(h uuid, w date)
 RETURNS integer
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare ch record; d int; due timestamptz; chosen uuid; last_user uuid; total int:=0; maxd int;
begin
 if not equify_private.is_owner(h) then raise exception 'Accès refusé'; end if;
 if w is null or extract(isodow from w)<>1 or w<current_date-7 or w>current_date+60 then raise exception 'Choisir un lundi proche'; end if;
 perform pg_advisory_xact_lock(hashtextextended(h::text,0));
 for ch in select * from public.chores where household_id=h and active order by difficulty desc,id loop
  if ch.frequency='once' and exists(select 1 from public.assignments where chore_id=ch.id) then continue; end if;
  maxd:=case when ch.frequency='daily' then 6 else 0 end;
  for d in 0..maxd loop
   due:=((w+(case when ch.frequency='daily' then d else 6 end))+time '22:00') at time zone 'Africa/Algiers';
   if exists(select 1 from public.assignments where chore_id=ch.id and scheduled_due_at=due) then continue; end if;
   select user_id into last_user from public.assignments where chore_id=ch.id and due_at<due order by due_at desc limit 1;
   select m.user_id into chosen from public.household_members m where m.household_id=h and (m.absent_until is null or m.absent_until < (due at time zone 'Africa/Algiers')::date)
   order by (select coalesce(sum(a.base_points),0) from public.assignments a where a.household_id=h and a.user_id=m.user_id and a.due_at>=w::timestamptz-interval '4 weeks' and a.due_at<w::timestamptz+interval '7 days'), (m.user_id=last_user) asc nulls first,random() limit 1;
   if chosen is not null then
    insert into public.assignments(chore_id,household_id,user_id,due_at,scheduled_due_at,base_points) values(ch.id,h,chosen,due,due,ch.difficulty) on conflict(chore_id,scheduled_due_at) do nothing;
    if found then total:=total+1; end if;
   end if;
  end loop;
 end loop; return total;
end $function$;
revoke all on function equify_private.plan_week(uuid, date) from public, anon, authenticated;
grant execute on function equify_private.plan_week(uuid, date) to authenticated;

CREATE OR REPLACE FUNCTION equify_private.request_change(a uuid, k text, t uuid, d timestamp with time zone)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare ar public.assignments; rid uuid;
begin
 select * into ar from public.assignments where id=a and user_id=auth.uid() and completed_at is null;
 if not found then raise exception 'Accès refusé'; end if;
 if k='swap' and (t is null or t=auth.uid()) then raise exception 'Choisir un autre membre'; end if;
 if k='postpone' and (d is null or d<=ar.due_at) then raise exception 'Choisir une date ultérieure'; end if;
 insert into public.assignment_requests(household_id,assignment_id,requester_id,target_user_id,proposed_due_at,kind) values(ar.household_id,a,auth.uid(),t,d,k) returning id into rid; return rid;
end $function$;
revoke all on function equify_private.request_change(uuid, text, uuid, timestamp with time zone) from public, anon, authenticated;
grant execute on function equify_private.request_change(uuid, text, uuid, timestamp with time zone) to authenticated;

CREATE OR REPLACE FUNCTION equify_private.set_member(h uuid, n text, absent date)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
 if auth.uid() is null or n is null or length(trim(n)) not between 1 and 60 then raise exception 'Nom invalide'; end if;
 update public.household_members set display_name=trim(n),absent_until=absent where household_id=h and user_id=auth.uid();
 if not found then raise exception 'Accès refusé'; end if;
end $function$;
revoke all on function equify_private.set_member(uuid, text, date) from public, anon, authenticated;
grant execute on function equify_private.set_member(uuid, text, date) to authenticated;

CREATE OR REPLACE FUNCTION public.equify_complete(a uuid)
 RETURNS integer
 LANGUAGE sql
 SET search_path TO ''
AS $function$ select equify_private.complete_assignment(a) $function$;
revoke all on function public.equify_complete(uuid) from public, anon, authenticated;
grant execute on function public.equify_complete(uuid) to authenticated;

CREATE OR REPLACE FUNCTION public.equify_decide(r uuid, accept boolean)
 RETURNS void
 LANGUAGE sql
 SET search_path TO ''
AS $function$ select equify_private.decide_change(r,accept) $function$;
revoke all on function public.equify_decide(uuid, boolean) from public, anon, authenticated;
grant execute on function public.equify_decide(uuid, boolean) to authenticated;

CREATE OR REPLACE FUNCTION public.equify_invite(h uuid)
 RETURNS text
 LANGUAGE sql
 SET search_path TO ''
AS $function$ select equify_private.make_invite(h) $function$;
revoke all on function public.equify_invite(uuid) from public, anon, authenticated;
grant execute on function public.equify_invite(uuid) to authenticated;

CREATE OR REPLACE FUNCTION public.equify_join(c text, n text)
 RETURNS uuid
 LANGUAGE sql
 SET search_path TO ''
AS $function$ select equify_private.join_home(c,n) $function$;
revoke all on function public.equify_join(text, text) from public, anon, authenticated;
grant execute on function public.equify_join(text, text) to authenticated;

CREATE OR REPLACE FUNCTION public.equify_member(h uuid, n text, absent date)
 RETURNS void
 LANGUAGE sql
 SET search_path TO ''
AS $function$ select equify_private.set_member(h,n,absent) $function$;
revoke all on function public.equify_member(uuid, text, date) from public, anon, authenticated;
grant execute on function public.equify_member(uuid, text, date) to authenticated;

CREATE OR REPLACE FUNCTION public.equify_plan(h uuid, w date)
 RETURNS integer
 LANGUAGE sql
 SET search_path TO ''
AS $function$ select equify_private.plan_week(h,w) $function$;
revoke all on function public.equify_plan(uuid, date) from public, anon, authenticated;
grant execute on function public.equify_plan(uuid, date) to authenticated;

CREATE OR REPLACE FUNCTION public.equify_request(a uuid, k text, t uuid, d timestamp with time zone)
 RETURNS uuid
 LANGUAGE sql
 SET search_path TO ''
AS $function$ select equify_private.request_change(a,k,t,d) $function$;
revoke all on function public.equify_request(uuid, text, uuid, timestamp with time zone) from public, anon, authenticated;
grant execute on function public.equify_request(uuid, text, uuid, timestamp with time zone) to authenticated;

CREATE TRIGGER equify_add_owner AFTER INSERT ON public.households FOR EACH ROW EXECUTE FUNCTION equify_private.add_owner_member();
create policy equify_invite_attempts_deny on equify_private.invite_attempts as RESTRICTIVE for ALL to anon, authenticated using (false) with check (false);
create policy equify_requests_read on public.assignment_requests as PERMISSIVE for SELECT to authenticated using (equify_private.is_member(household_id));
create policy assignment_read on public.assignments as PERMISSIVE for SELECT to authenticated using (equify_private.is_member(household_id));
create policy chore_read on public.chores as PERMISSIVE for SELECT to authenticated using (equify_private.is_member(household_id));
create policy equify_chore_insert on public.chores as PERMISSIVE for INSERT to authenticated with check (equify_private.is_owner(household_id));
create policy equify_chore_update on public.chores as PERMISSIVE for UPDATE to authenticated using (equify_private.is_owner(household_id)) with check (equify_private.is_owner(household_id));
create policy equify_invites_owner_read on public.household_invites as PERMISSIVE for SELECT to authenticated using (equify_private.is_owner(household_id));
create policy member_read on public.household_members as PERMISSIVE for SELECT to authenticated using (equify_private.is_member(household_id));
create policy household_delete on public.households as PERMISSIVE for DELETE to authenticated using ((owner_id = ( SELECT auth.uid() AS uid)));
create policy household_insert on public.households as PERMISSIVE for INSERT to authenticated with check ((owner_id = ( SELECT auth.uid() AS uid)));
create policy household_read on public.households as PERMISSIVE for SELECT to authenticated using (((owner_id = ( SELECT auth.uid() AS uid)) OR equify_private.is_member(id)));
create policy household_update on public.households as PERMISSIVE for UPDATE to authenticated using ((owner_id = ( SELECT auth.uid() AS uid))) with check ((owner_id = ( SELECT auth.uid() AS uid)));
create policy equify_reward_delete on public.weekly_rewards as PERMISSIVE for DELETE to authenticated using (equify_private.is_owner(household_id));
create policy equify_reward_insert on public.weekly_rewards as PERMISSIVE for INSERT to authenticated with check (equify_private.is_owner(household_id));
create policy equify_reward_update on public.weekly_rewards as PERMISSIVE for UPDATE to authenticated using (equify_private.is_owner(household_id)) with check (equify_private.is_owner(household_id));
create policy equify_rewards_read on public.weekly_rewards as PERMISSIVE for SELECT to authenticated using (equify_private.is_member(household_id));
grant select on table public.assignment_requests to authenticated;
grant select on table public.assignments to authenticated;
grant insert, select, update on table public.chores to authenticated;
grant select on table public.household_invites to authenticated;
grant select on table public.household_members to authenticated;
grant insert, select, update on table public.households to authenticated;
grant delete, insert, select, update on table public.weekly_rewards to authenticated;
