-- Échanges réciproques. Les transferts et reports de la V2 gardent leur API.
create table public.chore_exchanges (
  id uuid primary key default gen_random_uuid(),
  household_id uuid not null references public.households(id) on delete cascade,
  offered_assignment_id uuid not null constraint equify_exchange_offer_fk references public.assignments(id) on delete cascade,
  requested_assignment_id uuid not null constraint equify_exchange_request_fk references public.assignments(id) on delete cascade,
  requester_id uuid not null,
  recipient_id uuid not null,
  status text not null default 'pending' check (status in ('pending','accepted','declined','cancelled','obsolete')),
  created_at timestamptz not null default now(),
  decided_at timestamptz,
  check (offered_assignment_id <> requested_assignment_id and requester_id <> recipient_id),
  check ((status = 'pending') = (decided_at is null)),
  foreign key (household_id, requester_id) references public.household_members(household_id, user_id) on delete cascade,
  foreign key (household_id, recipient_id) references public.household_members(household_id, user_id) on delete cascade
);
alter table public.chore_exchanges enable row level security;
revoke all on public.chore_exchanges from public, anon, authenticated;
grant select on public.chore_exchanges to authenticated;
create policy equify_exchange_participants on public.chore_exchanges for select to authenticated
using (((select auth.uid()) in (requester_id, recipient_id)) and equify_private.is_member(household_id));
create index equify_exchange_offered on public.chore_exchanges(offered_assignment_id, status);
create index equify_exchange_requested on public.chore_exchanges(requested_assignment_id, status);
create index equify_exchange_requester on public.chore_exchanges(household_id, requester_id, created_at desc);
create index equify_exchange_recipient on public.chore_exchanges(household_id, recipient_id, created_at desc);
create index equify_week_completions on public.assignments(household_id, completed_at) where completed_at is not null;

create function equify_private.offer_exchange(offered uuid, requested uuid) returns uuid
language plpgsql security definer set search_path = '' as $$
declare
  actor uuid := auth.uid();
  home uuid;
  mine public.assignments;
  theirs public.assignments;
  previous uuid;
begin
  if actor is null or offered is null or requested is null or offered = requested then
    raise exception 'Choisis deux corvées distinctes.' using errcode = '22023';
  end if;
  select a.household_id into home from public.assignments a where a.id = offered and a.user_id = actor;
  if home is null or not equify_private.is_member(home) then
    raise exception 'Cette corvée ne t’est pas attribuée.' using errcode = '42501';
  end if;
  -- Les décisions prennent les deux verrous dans ce même ordre.
  perform a.id from public.assignments a where a.household_id = home and a.id in (offered, requested) order by a.id for update;
  select * into mine from public.assignments a where a.id = offered and a.household_id = home;
  select * into theirs from public.assignments a where a.id = requested and a.household_id = home;
  if mine.id is null or mine.user_id <> actor or theirs.id is null or theirs.user_id = actor then
    raise exception 'Choisis la corvée d’un autre membre du même foyer.' using errcode = '42501';
  end if;
  if mine.completed_at is not null or theirs.completed_at is not null then
    raise exception 'Une de ces corvées est déjà terminée.' using errcode = '55000';
  end if;
  select e.id into previous from public.chore_exchanges e
   where e.offered_assignment_id = offered and e.requested_assignment_id = requested and e.requester_id = actor and e.status = 'pending';
  if previous is not null then return previous; end if;
  if exists (select 1 from public.chore_exchanges e where e.status = 'pending'
             and (e.offered_assignment_id in (offered,requested) or e.requested_assignment_id in (offered,requested)))
     or exists (select 1 from public.assignment_requests r where r.assignment_id in (offered,requested) and r.status = 'pending') then
    raise exception 'Une demande est déjà en attente pour une de ces corvées.' using errcode = '55000';
  end if;
  insert into public.chore_exchanges(household_id,offered_assignment_id,requested_assignment_id,requester_id,recipient_id)
    values (home,offered,requested,actor,theirs.user_id) returning id into previous;
  return previous;
end $$;

create function equify_private.reply_exchange(exchange_id uuid, decision text) returns text
language plpgsql security definer set search_path = '' as $$
declare
  actor uuid := auth.uid();
  offer public.chore_exchanges;
  result text;
begin
  if decision is null or decision not in ('accept','decline','cancel') then
    raise exception 'Réponse inconnue.' using errcode = '22023';
  end if;
  select * into offer from public.chore_exchanges e where e.id = exchange_id and actor in (e.requester_id,e.recipient_id);
  if offer.id is null or not equify_private.is_member(offer.household_id)
      or (decision = 'cancel' and actor <> offer.requester_id)
      or (decision <> 'cancel' and actor <> offer.recipient_id) then
    raise exception 'Cette réponse est réservée au participant concerné.' using errcode = '42501';
  end if;
  perform a.id from public.assignments a where a.id in (offer.offered_assignment_id,offer.requested_assignment_id) order by a.id for update;
  select * into offer from public.chore_exchanges e where e.id = exchange_id for update;
  if not found then raise exception 'Échange introuvable.' using errcode = '55000'; end if;
  if offer.status <> 'pending' then return offer.status; end if;
  result := case decision when 'accept' then 'accepted' when 'decline' then 'declined' else 'cancelled' end;
  if decision = 'accept' and (
      (select count(*) from public.assignments a where a.household_id = offer.household_id and a.completed_at is null
          and ((a.id = offer.offered_assignment_id and a.user_id = offer.requester_id)
            or (a.id = offer.requested_assignment_id and a.user_id = offer.recipient_id))) <> 2
      or exists (select 1 from public.assignments a join public.household_members m on m.household_id = a.household_id
                   and m.user_id = case a.id when offer.offered_assignment_id then offer.recipient_id else offer.requester_id end
                 where a.id in (offer.offered_assignment_id,offer.requested_assignment_id)
                   and m.absent_until >= (a.due_at at time zone 'Africa/Algiers')::date)) then
    result := 'obsolete';
  end if;
  update public.chore_exchanges set status = result, decided_at = now() where id = exchange_id;
  if result = 'accepted' then
    -- Une seule écriture permute les responsables. Les échéances et barèmes suivent la corvée.
    update public.assignments set user_id = case id when offer.offered_assignment_id then offer.recipient_id else offer.requester_id end
      where id in (offer.offered_assignment_id,offer.requested_assignment_id);
  end if;
  return result;
end $$;

create function equify_private.expire_changed_exchange() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  update public.chore_exchanges set status = 'obsolete', decided_at = now()
  where status = 'pending' and (offered_assignment_id = new.id or requested_assignment_id = new.id);
  return new;
end $$;
create trigger equify_exchange_assignment_changed after update of user_id, completed_at, due_at on public.assignments
for each row when (old.user_id is distinct from new.user_id or old.completed_at is distinct from new.completed_at or old.due_at is distinct from new.due_at)
execute function equify_private.expire_changed_exchange();

create function equify_private.guard_change_request() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  perform a.id from public.assignments a where a.id = new.assignment_id and a.household_id = new.household_id
    and a.user_id = new.requester_id and a.completed_at is null for update;
  if not found then raise exception 'Cette attribution a changé.' using errcode = '55000'; end if;
  if exists (select 1 from public.chore_exchanges e where e.status = 'pending'
             and (e.offered_assignment_id = new.assignment_id or e.requested_assignment_id = new.assignment_id)) then
    raise exception 'Un échange est en attente pour cette corvée.' using errcode = '55000';
  end if;
  return new;
end $$;
create trigger equify_guard_change_request before insert on public.assignment_requests
for each row execute function equify_private.guard_change_request();

create function public.equify_offer_exchange(offered uuid, requested uuid) returns uuid
language sql security invoker set search_path = '' as $$ select equify_private.offer_exchange(offered, requested) $$;
create function public.equify_reply_exchange(exchange_id uuid, decision text) returns text
language sql security invoker set search_path = '' as $$ select equify_private.reply_exchange(exchange_id, decision) $$;

-- La période porte sur le moment de validation, y compris pour une tâche échue auparavant.
create function public.equify_week_scores(h uuid, w date)
returns table (user_id uuid, display_name text, role text, points bigint, completed_count bigint, place bigint)
language plpgsql stable security invoker set search_path = '' as $$
begin
  if w is null or extract(isodow from w) <> 1 then raise exception 'La semaine commence le lundi.' using errcode = '22023'; end if;
  return query
    with totals as (
      select a.user_id, sum(a.points) as points, count(*) as done
      from public.assignments a where a.household_id = h
        and a.completed_at >= (w::timestamp at time zone 'Africa/Algiers')
        and a.completed_at < ((w + 7)::timestamp at time zone 'Africa/Algiers')
      group by a.user_id
    ), members as (
      select m.user_id, m.display_name, m.role, coalesce(t.points,0) as points, coalesce(t.done,0) as done
      from public.household_members m left join totals t on t.user_id = m.user_id where m.household_id = h
    )
    select m.user_id, m.display_name, m.role, m.points, m.done, dense_rank() over (order by m.points desc)
    from members m order by m.points desc, m.display_name, m.user_id;
end $$;

revoke all on function equify_private.expire_changed_exchange(), equify_private.guard_change_request() from public, anon, authenticated;
revoke all on function equify_private.offer_exchange(uuid,uuid), equify_private.reply_exchange(uuid,text),
 public.equify_offer_exchange(uuid,uuid), public.equify_reply_exchange(uuid,text), public.equify_week_scores(uuid,date) from public, anon, authenticated;
grant execute on function equify_private.offer_exchange(uuid,uuid), equify_private.reply_exchange(uuid,text),
 public.equify_offer_exchange(uuid,uuid), public.equify_reply_exchange(uuid,text), public.equify_week_scores(uuid,date) to authenticated;
