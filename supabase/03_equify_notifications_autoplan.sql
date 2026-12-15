
-- Opt-in automatic planning and private notification inbox.
alter table public.households add column auto_plan boolean not null default false;
create table public.equify_notifications (
 id uuid primary key default gen_random_uuid(),
 household_id uuid not null,
 user_id uuid not null,
 kind text not null check(kind in ('assignment','request','exchange','decision')),
 title text not null,
 body text not null default '',
 created_at timestamptz not null default now(),
 read_at timestamptz,
 foreign key(household_id,user_id) references public.household_members(household_id,user_id) on delete cascade
);
alter table public.equify_notifications enable row level security;
revoke all on public.equify_notifications from public,anon,authenticated;
grant select on public.equify_notifications to authenticated;
grant update(read_at) on public.equify_notifications to authenticated;
create policy equify_inbox_read on public.equify_notifications for select to authenticated using (user_id=(select auth.uid()) and equify_private.is_member(household_id));
create policy equify_inbox_mark on public.equify_notifications for update to authenticated using (user_id=(select auth.uid()) and equify_private.is_member(household_id)) with check (user_id=(select auth.uid()) and equify_private.is_member(household_id));
create index equify_notifications_recipient on public.equify_notifications(household_id,user_id,created_at desc,id);
create index equify_notifications_unread on public.equify_notifications(user_id,household_id) where read_at is null;

create function equify_private.notify(h uuid,u uuid,k text,t text,b text) returns void
language sql security definer set search_path='' as $$
 insert into public.equify_notifications(household_id,user_id,kind,title,body)
 select h,u,k,t,b where exists(select 1 from public.household_members m where m.household_id=h and m.user_id=u);
$$;
create function equify_private.notify_assignment() returns trigger language plpgsql security definer set search_path='' as $$
declare subject text;
begin
 if tg_op='UPDATE' and new.user_id=old.user_id then return new; end if;
 select title into subject from public.chores where id=new.chore_id;
 perform equify_private.notify(new.household_id,new.user_id,'assignment','Nouvelle corvée',coalesce(subject,'Corvée')||' · échéance '||to_char(new.due_at at time zone 'Africa/Algiers','DD/MM/YYYY'));
 return new;
end $$;
create trigger equify_notify_assignment after insert or update of user_id on public.assignments for each row execute function equify_private.notify_assignment();
create function equify_private.notify_request() returns trigger language plpgsql security definer set search_path='' as $$
declare recipient uuid; subject text;
begin
 select c.title into subject from public.assignments a join public.chores c on c.id=a.chore_id where a.id=new.assignment_id;
 if tg_op='INSERT' then
  if new.kind='postpone' then select owner_id into recipient from public.households where id=new.household_id; else recipient:=new.target_user_id; end if;
  perform equify_private.notify(new.household_id,recipient,'request',case when new.kind='postpone' then 'Demande de report' else 'Proposition de transfert' end,coalesce(subject,'Corvée'));
 elsif new.status is distinct from old.status then
  perform equify_private.notify(new.household_id,new.requester_id,'decision',case when new.status='accepted' then 'Demande acceptée' else 'Demande refusée' end,coalesce(subject,'Corvée'));
 end if;
 return new;
end $$;
create trigger equify_notify_request after insert or update of status on public.assignment_requests for each row execute function equify_private.notify_request();
create function equify_private.notify_exchange() returns trigger language plpgsql security definer set search_path='' as $$
begin
 if tg_op='INSERT' then
  perform equify_private.notify(new.household_id,new.recipient_id,'exchange','Nouvelle proposition d’échange','Ouvre les demandes du foyer pour répondre.');
 elsif new.status is distinct from old.status then
  perform equify_private.notify(new.household_id, case when new.status='cancelled' then new.recipient_id else new.requester_id end,'decision',
  case new.status when 'accepted' then 'Échange accepté' when 'declined' then 'Échange refusé' when 'cancelled' then 'Échange retiré' else 'Échange caduc' end,'Consulte les demandes du foyer.');
 end if;
 return new;
end $$;
create trigger equify_notify_exchange after insert or update of status on public.chore_exchanges for each row execute function equify_private.notify_exchange();
revoke all on function equify_private.notify(uuid,uuid,text,text,text),equify_private.notify_assignment(),equify_private.notify_request(),equify_private.notify_exchange() from public,anon,authenticated;

CREATE FUNCTION equify_private.plan_week_core(h uuid, w date)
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
   order by (select coalesce(sum(a.base_points),0) from public.assignments a where a.household_id=h and a.user_id=m.user_id and a.due_at>=(w::timestamp at time zone 'Africa/Algiers')-interval '4 weeks' and a.due_at<(w::timestamp at time zone 'Africa/Algiers')+interval '7 days'), (m.user_id=last_user) asc nulls first,random() limit 1;
   if chosen is not null then
    insert into public.assignments(chore_id,household_id,user_id,due_at,scheduled_due_at,base_points) values(ch.id,h,chosen,due,due,ch.difficulty) on conflict(chore_id,scheduled_due_at) do nothing;
    if found then total:=total+1; end if;
   end if;
  end loop;
 end loop; return total;
end $function$
;

revoke all on function equify_private.plan_week_core(uuid,date) from public,anon,authenticated;
create or replace function equify_private.plan_week(h uuid,w date) returns integer
language plpgsql security definer set search_path='' as $$
begin
 if not equify_private.is_owner(h) then raise exception 'Accès refusé' using errcode='42501'; end if;
 return equify_private.plan_week_core(h,w);
end $$;
-- Only the database job owner can execute the batch routine.
create function equify_private.run_auto_plan(w date) returns integer language plpgsql security invoker set search_path='' as $$
declare h record; total int:=0;
begin
 if w is null or extract(isodow from w)<>1 then raise exception 'Lundi requis'; end if;
 for h in select id from public.households where auto_plan order by id loop
  begin
    total:=total+equify_private.plan_week_core(h.id,w);
  exception when others then raise warning 'Equify auto-plan failure for household %: %',h.id,sqlerrm;
  end;
 end loop;
 return total;
end $$;
revoke all on function equify_private.run_auto_plan(date) from public,anon,authenticated;

