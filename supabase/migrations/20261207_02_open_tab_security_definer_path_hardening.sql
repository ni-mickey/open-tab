-- Harden SECURITY DEFINER helpers by removing the mutable public search_path.
-- All referenced objects are explicitly schema-qualified; existing grants are preserved.

create or replace function public.current_user_role()
returns public.app_role
language sql
stable
security definer
set search_path = ''
as $function$
  select p.role
  from public.profiles p
  where p.id = (select auth.uid())
  limit 1;
$function$;

create or replace function public.has_admin_access()
returns boolean
language sql
stable
security definer
set search_path = ''
as $function$
  select coalesce(public.current_user_role() = 'admin'::public.app_role, false);
$function$;

create or replace function public.has_editor_access()
returns boolean
language sql
stable
security definer
set search_path = ''
as $function$
  select coalesce(
    public.current_user_role() in ('admin'::public.app_role, 'editor'::public.app_role),
    false
  );
$function$;

create or replace function public.get_poll_results(p_poll_id uuid)
returns table(option_id uuid, vote_count bigint)
language sql
stable
security definer
set search_path = ''
as $function$
  select o.id, count(v.id)::bigint
  from public.reader_poll_options o
  join public.reader_polls p on p.id = o.poll_id
  left join public.reader_poll_votes v on v.option_id = o.id
  where o.poll_id = p_poll_id
    and (p.is_active or public.has_editor_access())
  group by o.id
  order by o.sort_order;
$function$;
