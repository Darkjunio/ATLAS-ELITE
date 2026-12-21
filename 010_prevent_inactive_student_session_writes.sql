drop policy if exists "sessions insert own student" on public.workout_sessions;
create policy "sessions insert own student" on public.workout_sessions for insert to authenticated
with check(public.is_platform_admin() or exists(select 1 from public.students s where s.id=student_id and (s.personal_id=(select auth.uid()) or (s.user_id=(select auth.uid()) and s.status='active'))));
drop policy if exists "sets insert allowed" on public.exercise_sets;
create policy "sets insert allowed" on public.exercise_sets for insert to authenticated
with check(exists(select 1 from public.workout_sessions s join public.students st on st.id=s.student_id where s.id=session_id and (st.personal_id=(select auth.uid()) or (st.user_id=(select auth.uid()) and st.status='active') or public.is_platform_admin())));
drop policy if exists "sets update allowed" on public.exercise_sets;
create policy "sets update allowed" on public.exercise_sets for update to authenticated
using(exists(select 1 from public.workout_sessions s where s.id=session_id and public.can_access_student(s.student_id)))
with check(exists(select 1 from public.workout_sessions s join public.students st on st.id=s.student_id where s.id=session_id and (st.personal_id=(select auth.uid()) or (st.user_id=(select auth.uid()) and st.status='active') or public.is_platform_admin())));
