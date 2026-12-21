-- Keep student records and assessment history private; students can read but not erase trainer-owned records.
drop policy if exists "profiles select" on public.profiles;
drop policy if exists "profiles read self or admin" on public.profiles;
create policy "profiles select self or admin" on public.profiles for select to authenticated
  using (id = (select auth.uid()) or public.is_platform_admin());
drop policy if exists "membership read" on public.memberships;
drop policy if exists "memberships select" on public.memberships;
create policy "memberships select self or admin" on public.memberships for select to authenticated
  using (user_id = (select auth.uid()) or public.is_platform_admin());
drop policy if exists "students read" on public.students;
drop policy if exists "students select" on public.students;
create policy "students select own trainer or admin" on public.students for select to authenticated
  using (public.is_platform_admin() or personal_id = (select auth.uid()) or user_id = (select auth.uid()));

drop policy if exists "assessments access" on public.assessments;
create policy "assessments select allowed" on public.assessments for select to authenticated
  using (public.is_platform_admin() or personal_id = (select auth.uid()) or public.can_access_student(student_id));
create policy "assessments insert trainer" on public.assessments for insert to authenticated
  with check (public.is_platform_admin() or personal_id = (select auth.uid()));
create policy "assessments update trainer" on public.assessments for update to authenticated
  using (public.is_platform_admin() or personal_id = (select auth.uid()))
  with check (public.is_platform_admin() or personal_id = (select auth.uid()));
create policy "assessments delete trainer" on public.assessments for delete to authenticated
  using (public.is_platform_admin() or personal_id = (select auth.uid()));

drop policy if exists "measurements access" on public.measurements;
create policy "measurements select allowed" on public.measurements for select to authenticated
  using (exists (select 1 from public.assessments a where a.id = assessment_id and
    (a.personal_id = (select auth.uid()) or public.can_access_student(a.student_id) or public.is_platform_admin())));
create policy "measurements insert trainer" on public.measurements for insert to authenticated
  with check (exists (select 1 from public.assessments a where a.id = assessment_id and
    (a.personal_id = (select auth.uid()) or public.is_platform_admin())));
create policy "measurements update trainer" on public.measurements for update to authenticated
  using (exists (select 1 from public.assessments a where a.id = assessment_id and
    (a.personal_id = (select auth.uid()) or public.is_platform_admin())))
  with check (exists (select 1 from public.assessments a where a.id = assessment_id and
    (a.personal_id = (select auth.uid()) or public.is_platform_admin())));
create policy "measurements delete trainer" on public.measurements for delete to authenticated
  using (exists (select 1 from public.assessments a where a.id = assessment_id and
    (a.personal_id = (select auth.uid()) or public.is_platform_admin())));

drop policy if exists "sessions access" on public.workout_sessions;
create policy "sessions select allowed" on public.workout_sessions for select to authenticated
  using (public.can_access_student(student_id));
create policy "sessions insert own student" on public.workout_sessions for insert to authenticated
  with check (public.is_platform_admin() or exists (select 1 from public.students s where s.id = student_id
    and (s.personal_id = (select auth.uid()) or (s.user_id = (select auth.uid()) and s.status = 'active'))));
create policy "sessions update own" on public.workout_sessions for update to authenticated
  using (public.can_access_student(student_id)) with check (public.can_access_student(student_id));
create policy "sessions delete trainer" on public.workout_sessions for delete to authenticated
  using (public.is_platform_admin() or exists (select 1 from public.students s where s.id = student_id and s.personal_id = (select auth.uid())));

drop policy if exists "sets access" on public.exercise_sets;
create policy "sets select allowed" on public.exercise_sets for select to authenticated
  using (exists (select 1 from public.workout_sessions s where s.id = session_id and public.can_access_student(s.student_id)));
create policy "sets insert allowed" on public.exercise_sets for insert to authenticated
  with check (exists (select 1 from public.workout_sessions s join public.students st on st.id = s.student_id
    where s.id = session_id and (st.personal_id = (select auth.uid()) or (st.user_id = (select auth.uid()) and st.status = 'active') or public.is_platform_admin())));
create policy "sets update allowed" on public.exercise_sets for update to authenticated
  using (exists (select 1 from public.workout_sessions s where s.id = session_id and public.can_access_student(s.student_id)))
  with check (exists (select 1 from public.workout_sessions s join public.students st on st.id = s.student_id
    where s.id = session_id and (st.personal_id = (select auth.uid()) or (st.user_id = (select auth.uid()) and st.status = 'active') or public.is_platform_admin())));
create policy "sets delete trainer" on public.exercise_sets for delete to authenticated
  using (exists (select 1 from public.workout_sessions s join public.students st on st.id = s.student_id
    where s.id = session_id and (st.personal_id = (select auth.uid()) or public.is_platform_admin())));

drop policy if exists "subscriptions org read" on public.subscriptions;
drop policy if exists "subscriptions select" on public.subscriptions;
create policy "subscriptions select trainer or admin" on public.subscriptions for select to authenticated
  using (public.is_platform_admin() or exists (select 1 from public.memberships m
    where m.organization_id = subscriptions.organization_id and m.user_id = (select auth.uid()) and m.role = 'personal'));
drop policy if exists "payments admin or org" on public.payments;
drop policy if exists "payments select" on public.payments;
create policy "payments select trainer or admin" on public.payments for select to authenticated
  using (public.is_platform_admin() or exists (select 1 from public.subscriptions s join public.memberships m
    on m.organization_id = s.organization_id where s.id = subscription_id and m.user_id = (select auth.uid()) and m.role = 'personal'));
