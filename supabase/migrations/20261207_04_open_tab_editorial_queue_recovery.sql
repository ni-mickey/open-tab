-- Keep editorial processing moving without weakening source verification.
-- The writer rotates past transient failures and runs every ten minutes.
-- A separate verifier only considers recent, low-risk review articles.
do $$
declare
  v_writer_job_id bigint;
  v_verifier_job_id bigint;
begin
  select jobid into v_writer_job_id
  from cron.job
  where jobname = 'open-tab-ai-editorial-writer'
  limit 1;

  if v_writer_job_id is null then
    raise exception 'Missing cron job: open-tab-ai-editorial-writer';
  end if;

  perform cron.alter_job(
    job_id := v_writer_job_id,
    schedule := '*/10 * * * *',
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

  select jobid into v_verifier_job_id
  from cron.job
  where jobname = 'open-tab-recent-review-verifier'
  limit 1;

  if v_verifier_job_id is null then
    perform cron.schedule(
      'open-tab-recent-review-verifier',
      '7,37 * * * *',
      $job$
        select net.http_post(
          url := 'https://pescptzxxgtkzbneedda.supabase.co/functions/v1/open-tab-editorial-writer',
          headers := jsonb_build_object(
            'Content-Type', 'application/json',
            'x-open-tab-cron-secret',
            (select decrypted_secret from vault.decrypted_secrets where name = 'open_tab_cron_secret')
          ),
          body := jsonb_build_object('task', 'verify-recent'),
          timeout_milliseconds := 120000
        );
      $job$
    );
  else
    perform cron.alter_job(
      job_id := v_verifier_job_id,
      schedule := '7,37 * * * *',
      command := $job$
        select net.http_post(
          url := 'https://pescptzxxgtkzbneedda.supabase.co/functions/v1/open-tab-editorial-writer',
          headers := jsonb_build_object(
            'Content-Type', 'application/json',
            'x-open-tab-cron-secret',
            (select decrypted_secret from vault.decrypted_secrets where name = 'open_tab_cron_secret')
          ),
          body := jsonb_build_object('task', 'verify-recent'),
          timeout_milliseconds := 120000
        );
      $job$
    );
  end if;
end
$$;
