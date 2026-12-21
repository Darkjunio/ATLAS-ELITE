-- Idempotent set logging: a student can update the same set while tracking a session.
alter table public.exercise_sets
  add constraint exercise_sets_session_exercise_number_key
  unique (session_id, workout_exercise_id, set_number);

-- Expose only authenticated application operations; RLS remains enabled on every table.
grant usage on schema public to anon, authenticated;
grant select, insert, update, delete on all tables in schema public to authenticated;
grant select on public.exercises, public.plans to anon;

-- Trigger functions are callable only by their database triggers, not by API clients.
revoke all on function public.handle_new_user() from public, anon, authenticated;
revoke all on function public.provision_personal_workspace() from public, anon, authenticated;
-- Boolean helper functions are used by RLS policies for signed-in requests only.
revoke execute on function public.is_platform_admin() from public, anon;
revoke execute on function public.is_org_member(uuid) from public, anon;
revoke execute on function public.can_access_student(uuid) from public, anon;
grant execute on function public.is_platform_admin() to authenticated;
grant execute on function public.is_org_member(uuid) to authenticated;
grant execute on function public.can_access_student(uuid) to authenticated;
