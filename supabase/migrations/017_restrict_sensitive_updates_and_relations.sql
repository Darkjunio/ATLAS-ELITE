-- Restrict authenticated updates to the exact columns used by the application.
-- Relationship/ownership columns remain writable only by trusted database routines.
revoke update on table
  public.profiles,
  public.students,
  public.workouts,
  public.workout_sessions,
  public.exercise_sets,
  public.plans,
  public.subscriptions,
  public.privacy_requests
from authenticated;

grant update (full_name, role) on public.profiles to authenticated;
grant update (full_name, email, goal, status, consent_confirmed, consent_confirmed_at)
  on public.students to authenticated;
grant update (status) on public.workouts to authenticated;
grant update (completed_at, feedback) on public.workout_sessions to authenticated;
grant update (session_id, workout_exercise_id, set_number, reps_completed, load, completed)
  on public.exercise_sets to authenticated;
grant update (active) on public.plans to authenticated;
grant update (status) on public.subscriptions to authenticated;
grant update (status, response, handled_by, updated_at)
  on public.privacy_requests to authenticated;

-- Linked student records are deactivated, not deleted, by the trainer UI.
-- Enforce the same rule at the database layer so history cannot be cascaded away.
drop policy if exists "students delete" on public.students;
create policy "students delete unlinked or admin" on public.students
  for delete to authenticated
  using (
    public.is_platform_admin()
    or (personal_id = (select auth.uid()) and user_id is null)
  );

-- A session must reference a workout assigned to the same student.
-- Students can only start a published workout; trainers/admins remain scoped to ownership.
drop policy if exists "sessions insert own student" on public.workout_sessions;
create policy "sessions insert own student" on public.workout_sessions
  for insert to authenticated
  with check (
    exists (
      select 1
      from public.students st
      join public.workouts w on w.student_id = st.id
      where st.id = workout_sessions.student_id
        and w.id = workout_sessions.workout_id
        and st.consent_confirmed = true
        and (
          public.is_platform_admin()
          or (st.personal_id = (select auth.uid()) and w.personal_id = (select auth.uid()))
          or (st.user_id = (select auth.uid()) and st.status = 'active' and w.status = 'published')
        )
    )
  );

-- A logged set must belong to an exercise inside the workout used by its session.
drop policy if exists "sets insert allowed" on public.exercise_sets;
create policy "sets insert allowed" on public.exercise_sets
  for insert to authenticated
  with check (
    exists (
      select 1
      from public.workout_sessions s
      join public.students st on st.id = s.student_id
      join public.workout_exercises we on we.id = exercise_sets.workout_exercise_id
      join public.workout_days d on d.id = we.workout_day_id and d.workout_id = s.workout_id
      where s.id = exercise_sets.session_id
        and st.consent_confirmed = true
        and (
          st.personal_id = (select auth.uid())
          or (st.user_id = (select auth.uid()) and st.status = 'active')
          or public.is_platform_admin()
        )
    )
  );

drop policy if exists "sets update allowed" on public.exercise_sets;
create policy "sets update allowed" on public.exercise_sets
  for update to authenticated
  using (
    exists (
      select 1 from public.workout_sessions s
      where s.id = exercise_sets.session_id
        and public.can_access_student(s.student_id)
    )
  )
  with check (
    exists (
      select 1
      from public.workout_sessions s
      join public.students st on st.id = s.student_id
      join public.workout_exercises we on we.id = exercise_sets.workout_exercise_id
      join public.workout_days d on d.id = we.workout_day_id and d.workout_id = s.workout_id
      where s.id = exercise_sets.session_id
        and st.consent_confirmed = true
        and (
          st.personal_id = (select auth.uid())
          or (st.user_id = (select auth.uid()) and st.status = 'active')
          or public.is_platform_admin()
        )
    )
  );
