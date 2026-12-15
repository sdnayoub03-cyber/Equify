-- Optionnel sur un projet Supabase neuf. Horaire GMT (Alger = GMT+1).
create extension if not exists pg_cron;
select cron.schedule('equify-weekly-planning','0 19 * * 0',$job$select equify_private.run_auto_plan(date_trunc('week',now() at time zone 'Africa/Algiers')::date+7);$job$);
