-- Device registrations are private and user-scoped; queue is accessible only to the dispatcher.
create table public.equify_push_devices (
  user_id uuid not null references auth.users(id) on delete cascade,
  installation_id uuid not null,
  token text not null check (length(token) between 20 and 4096),
  updated_at timestamptz not null default now(),
  primary key (user_id, installation_id),
  unique(token)
);
alter table public.equify_push_devices enable row level security;
revoke all on public.equify_push_devices from public, anon, authenticated;
grant select, insert, update, delete on public.equify_push_devices to authenticated;
create policy push_own_devices on public.equify_push_devices for all to authenticated
using (user_id=(select auth.uid())) with check (user_id=(select auth.uid()));

create table equify_private.push_queue (
  id uuid primary key default gen_random_uuid(),
  notification_id uuid not null references public.equify_notifications(id) on delete cascade,
  user_id uuid not null,
  installation_id uuid not null,
  created_at timestamptz not null default now(),
  next_attempt timestamptz not null default now(),
  attempts int not null default 0,
  lease_id uuid,
  status text not null default 'pending' check(status in ('pending','sent','dead')),
  foreign key(user_id,installation_id) references public.equify_push_devices(user_id,installation_id) on delete cascade,
  unique(notification_id,user_id,installation_id)
);
alter table equify_private.push_queue enable row level security;
revoke all on equify_private.push_queue from public,anon,authenticated;
create index equify_push_pending on equify_private.push_queue(next_attempt) where status='pending';

create function equify_private.enqueue_push() returns trigger
language plpgsql security definer set search_path='' as $$
begin
  insert into equify_private.push_queue(notification_id,user_id,installation_id)
  select new.id,d.user_id,d.installation_id from public.equify_push_devices d
  where d.user_id=new.user_id and d.updated_at > now()-interval '60 days'
  on conflict do nothing;
  return new;
end $$;
revoke all on function equify_private.enqueue_push() from public,anon,authenticated;
create trigger equify_enqueue_push after insert on public.equify_notifications
for each row execute function equify_private.enqueue_push();

-- Only the privileged worker can lease work. No notification content is exported.
create function public.equify_claim_push() returns table(job_id uuid, lease uuid, token text)
language sql security definer set search_path='' as $$
  with picked as (
    select q.id from equify_private.push_queue q
    join public.equify_push_devices d using(user_id,installation_id)
    join public.equify_notifications n on n.id=q.notification_id
    where q.status='pending' and q.next_attempt<=now() and q.attempts<6
      and q.created_at>now()-interval '24 hours' and d.updated_at>now()-interval '60 days'
      and n.read_at is null
    order by q.next_attempt limit 50 for update of q skip locked
  ), claimed as (
    update equify_private.push_queue q set attempts=q.attempts+1,
    next_attempt=now()+interval '5 minutes',lease_id=gen_random_uuid()
    from picked where q.id=picked.id returning q.*
  )
  select c.id,c.lease_id,d.token from claimed c
  join public.equify_push_devices d using(user_id,installation_id);
$$;
create function public.equify_finish_push(p_job uuid,p_lease uuid,p_token text,p_result text)
returns void language plpgsql security definer set search_path='' as $$
declare j equify_private.push_queue%rowtype;
begin
  if p_result not in ('sent','retry','invalid','dead') then raise exception 'Invalid result'; end if;
  select * into j from equify_private.push_queue where id=p_job and lease_id=p_lease and status='pending' for update;
  if not found then return; end if;
  if p_result='invalid' then
    delete from public.equify_push_devices where user_id=j.user_id and installation_id=j.installation_id and token=p_token;
  end if;
  update equify_private.push_queue set status=case
    when p_result='sent' then 'sent' when p_result='retry' and j.attempts<6 then 'pending' else 'dead' end,
    lease_id=null,next_attempt=now()+make_interval(mins=>least(60,2^j.attempts)::int)
  where id=j.id and lease_id=p_lease;
end $$;
create function public.equify_prune_push() returns void language sql security definer set search_path='' as $$
  delete from equify_private.push_queue where created_at<now()-interval '2 days';
  delete from public.equify_push_devices where updated_at<now()-interval '90 days';
$$;
revoke all on function public.equify_claim_push(),public.equify_finish_push(uuid,uuid,text,text),public.equify_prune_push() from public,anon,authenticated;
grant execute on function public.equify_claim_push(),public.equify_finish_push(uuid,uuid,text,text),public.equify_prune_push() to service_role;
