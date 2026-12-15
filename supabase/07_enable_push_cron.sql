-- RUN ONLY once the two Edge Function secrets AND matching Vault secret exist.
-- Set the Vault secret 'equify_push_worker_secret' via the Supabase dashboard.
create extension if not exists pg_net;
select cron.schedule('equify-push-dispatch','* * * * *', $$
  select net.http_post(
      url := 'https://YOUR_PROJECT_REF.supabase.co/functions/v1/equify-push',
      headers := jsonb_build_object('Content-Type','application/json',
        'x-equify-worker-secret',(select decrypted_secret from vault.decrypted_secrets where name='equify_push_worker_secret')),
      body := '{}'::jsonb, timeout_milliseconds := 120000
  ) where exists(select 1 from vault.decrypted_secrets where name='equify_push_worker_secret');
$$);
