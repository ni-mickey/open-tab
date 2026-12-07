-- Repair OPEN TAB's hourly newsroom timing and HTTP request timeouts.
-- All times are UTC. 15:00 UTC is the 18:00 Africa/Nairobi health audit.
-- Resolve jobs by their stable names; never hard-code pg_cron job IDs.

do $$
declare
  v_job_id bigint;
begin
  select jobid into v_job_id
  from cron.job
  where jobname = 'open-tab-daily-story-discovery'
  limit 1;

  if v_job_id is null then
    raise exception 'Missing cron job: open-tab-daily-story-discovery';
  end if;

  perform cron.alter_job(
    job_id := v_job_id,
    schedule := '0 * * * *',
    command := $job$
      select net.http_post(
        url := 'https://pescptzxxgtkzbneedda.supabase.co/functions/v1/open-tab-daily-editorial',
        headers := jsonb_build_object(
          'Content-Type', 'application/json',
          'x-open-tab-cron-secret',
          (select decrypted_secret from vault.decrypted_secrets where name = 'open_tab_cron_secret')
        ),
        body := jsonb_build_object('task', 'discover'),
        timeout_milliseconds := 120000
      );
    $job$
  );

  select jobid into v_job_id
  from cron.job
  where jobname = 'open-tab-hourly-watch-autopublish'
  limit 1;

  if v_job_id is null then
    raise exception 'Missing cron job: open-tab-hourly-watch-autopublish';
  end if;

  perform cron.alter_job(
    job_id := v_job_id,
    schedule := '5 * * * *',
    command := $job$
      select net.http_post(
        url := 'https://pescptzxxgtkzbneedda.supabase.co/functions/v1/open-tab-hourly-watch',
        headers := jsonb_build_object(
          'Content-Type', 'application/json',
          'x-open-tab-cron-secret',
          (select decrypted_secret from vault.decrypted_secrets where name = 'open_tab_cron_secret')
        ),
        body := jsonb_build_object('source', 'supabase-cron'),
        timeout_milliseconds := 120000
      );
    $job$
  );

  select jobid into v_job_id
  from cron.job
  where jobname = 'open-tab-ai-editorial-writer'
  limit 1;

  if v_job_id is null then
    raise exception 'Missing cron job: open-tab-ai-editorial-writer';
  end if;

  perform cron.alter_job(
    job_id := v_job_id,
    schedule := '10 * * * *',
    command := $job$
      select net.http_post(
        url := 'https://pescptzxxgtkzbneedda.supabase.co/functions/v1/open-tab-editorial-writer',
        headers := jsonb_build_object(
          'Content-Type', 'application/json',
          'x-open-tab-cron-secret',
          (select decrypted_secret from vault.decrypted_secrets where name = 'open_tab_cron_secret')
        ),
        body := jsonb_build_object('task', 'write'),
        timeout_milliseconds := 120000
      );
    $job$
  );

  select jobid into v_job_id
  from cron.job
  where jobname = 'open-tab-publisher-health-monitor'
  limit 1;

  if v_job_id is null then
    raise exception 'Missing cron job: open-tab-publisher-health-monitor';
  end if;

  perform cron.alter_job(
    job_id := v_job_id,
    schedule := '0 15 * * *',
    command := $job$
      select net.http_post(
        url := 'https://pescptzxxgtkzbneedda.supabase.co/functions/v1/open-tab-daily-editorial',
        headers := jsonb_build_object(
          'Content-Type', 'application/json',
          'x-open-tab-cron-secret',
          (select decrypted_secret from vault.decrypted_secrets where name = 'open_tab_cron_secret')
        ),
        body := jsonb_build_object('task', 'health'),
        timeout_milliseconds := 120000
      );
    $job$
  );
end
$$;
