-- Run after 08, the updated worker deployment, and FCM secret setup.
-- Short-lived signed requests contain no permanent secret; managed pg_net may
-- retain underlying public ACLs under its extension owner.
revoke all on schema net from public,anon,authenticated;
revoke all on all tables in schema net from public,anon,authenticated;
revoke all on all functions in schema net from public,anon,authenticated;
revoke all on all sequences in schema net from public,anon,authenticated;
create policy equify_push_queue_deny_clients on equify_private.push_queue for all to anon,authenticated using (false) with check(false);
select cron.schedule('equify-push-dispatch','* * * * *',$$select equify_private.dispatch_push('YOUR_PROJECT_REF',false);$$);
select cron.schedule('equify-push-prune','13 3 * * *',$$select public.equify_prune_push();$$);
