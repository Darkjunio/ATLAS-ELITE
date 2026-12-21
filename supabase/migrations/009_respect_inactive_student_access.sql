create or replace function private.can_access_student(sid uuid) returns boolean
language sql stable security definer set search_path=public
as $$ select private.is_platform_admin() or exists(select 1 from public.students s where s.id=sid and (s.personal_id=(select auth.uid()) or (s.user_id=(select auth.uid()) and s.status='active'))); $$;
revoke execute on function private.can_access_student(uuid) from public,anon;
grant execute on function private.can_access_student(uuid) to authenticated;
