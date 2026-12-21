-- Default-deny UPDATE on application tables. Grant only the fields used by the UI.
revoke update on all tables in schema public from authenticated;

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

-- New tables do not inherit broad UPDATE access for API users.
alter default privileges in schema public
  revoke update on tables from authenticated;
