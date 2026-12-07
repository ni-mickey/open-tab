-- The role helper is only needed by authenticated editorial policies and trusted
-- SECURITY DEFINER helpers. Do not expose it as an anonymous public RPC.

revoke all on function public.current_user_role() from public, anon;
grant execute on function public.current_user_role() to authenticated, service_role;
