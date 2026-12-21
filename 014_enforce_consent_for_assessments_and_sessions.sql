drop policy if exists "assessments insert with consent" on public.assessments;
create policy "assessments insert with consent" on public.assessments for insert to authenticated
  with check (exists (select 1 from public.students st where st.id = student_id and st.consent_confirmed = true and
    (public.is_platform_admin() or (personal_id = (select auth.uid()) and st.personal_id = (select auth.uid())))));
drop policy if exists "sessions insert own student" on public.workout_sessions;
create policy "sessions insert own student" on public.workout_sessions for insert to authenticated
  with check (exists (select 1 from public.students s where s.id = student_id and s.consent_confirmed = true and
    (public.is_platform_admin() or s.personal_id = (select auth.uid()) or (s.user_id = (select auth.uid()) and s.status = 'active'))));
drop policy if exists "sets insert allowed" on public.exercise_sets;
create policy "sets insert allowed" on public.exercise_sets for insert to authenticated
  with check (exists (select 1 from public.workout_sessions s join public.students st on st.id = s.student_id
    where s.id = session_id and st.consent_confirmed = true and
      (st.personal_id = (select auth.uid()) or (st.user_id = (select auth.uid()) and st.status = 'active') or public.is_platform_admin())));
drop policy if exists "sets update allowed" on public.exercise_sets;
create policy "sets update allowed" on public.exercise_sets for update to authenticated
  using (exists (select 1 from public.workout_sessions s where s.id = session_id and public.can_access_student(s.student_id)))
  with check (exists (select 1 from public.workout_sessions s join public.students st on st.id = s.student_id
    where s.id = session_id and st.consent_confirmed = true and
      (st.personal_id = (select auth.uid()) or (st.user_id = (select auth.uid()) and st.status = 'active') or public.is_platform_admin())));
drop policy if exists "measurements insert trainer" on public.measurements;
create policy "measurements insert with consent" on public.measurements for insert to authenticated
  with check (exists (select 1 from public.assessments a join public.students st on st.id = a.student_id
    where a.id = assessment_id and st.consent_confirmed = true and (a.personal_id = (select auth.uid()) or public.is_platform_admin())));
drop policy if exists "measurements update trainer" on public.measurements;
create policy "measurements update trainer" on public.measurements for update to authenticated
  using (exists (select 1 from public.assessments a where a.id = assessment_id and (a.personal_id = (select auth.uid()) or public.is_platform_admin())))
  with check (exists (select 1 from public.assessments a join public.students st on st.id = a.student_id
    where a.id = assessment_id and st.consent_confirmed = true and (a.personal_id = (select auth.uid()) or public.is_platform_admin())));
