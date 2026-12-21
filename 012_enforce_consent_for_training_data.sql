alter table public.students add column if not exists consent_confirmed boolean not null default false;
alter table public.students add column if not exists consent_confirmed_at timestamptz;
drop policy if exists "students insert with consent" on public.students;
drop policy if exists "students read" on public.students;
drop policy if exists "students personal insert" on public.students;
create policy "students insert with consent" on public.students for insert to authenticated
  with check ((personal_id = (select auth.uid()) or public.is_platform_admin()) and consent_confirmed = true);
drop policy if exists "students update own trainer" on public.students;
drop policy if exists "students personal update" on public.students;
create policy "students update own trainer" on public.students for update to authenticated
  using (personal_id = (select auth.uid()) or public.is_platform_admin())
  with check (personal_id = (select auth.uid()) or public.is_platform_admin());
drop policy if exists "workouts insert with consent" on public.workouts;
drop policy if exists "workouts personal insert" on public.workouts;
create policy "workouts insert with consent" on public.workouts for insert to authenticated
  with check (personal_id = (select auth.uid()) and exists (select 1 from public.students s
    where s.id = student_id and s.personal_id = (select auth.uid()) and s.consent_confirmed = true));
drop policy if exists "assessments insert with consent" on public.assessments;
drop policy if exists "assessments insert trainer" on public.assessments;
create policy "assessments insert with consent" on public.assessments for insert to authenticated
  with check (public.is_platform_admin() or (personal_id = (select auth.uid()) and exists (
    select 1 from public.students s where s.id = student_id and s.personal_id = (select auth.uid()) and s.consent_confirmed = true)));
drop policy if exists "personal creates own invites" on public.student_invites;
create policy "personal creates own invites" on public.student_invites for insert to authenticated
  with check (created_by = (select auth.uid()) and exists (select 1 from public.students s
    where s.id = student_id and s.personal_id = (select auth.uid()) and s.user_id is null and s.consent_confirmed = true));
drop policy if exists "sessions insert own student" on public.workout_sessions;
create policy "sessions insert own student" on public.workout_sessions for insert to authenticated
  with check (public.is_platform_admin() or exists (select 1 from public.students s where s.id = student_id
    and (s.personal_id = (select auth.uid()) or (s.user_id = (select auth.uid()) and s.status = 'active' and s.consent_confirmed = true))));
drop policy if exists "sets insert allowed" on public.exercise_sets;
create policy "sets insert allowed" on public.exercise_sets for insert to authenticated
  with check (exists (select 1 from public.workout_sessions s join public.students st on st.id = s.student_id
    where s.id = session_id and (st.personal_id = (select auth.uid()) or
      (st.user_id = (select auth.uid()) and st.status = 'active' and st.consent_confirmed = true) or public.is_platform_admin())));
drop policy if exists "sets update allowed" on public.exercise_sets;
create policy "sets update allowed" on public.exercise_sets for update to authenticated
  using (exists (select 1 from public.workout_sessions s where s.id = session_id and public.can_access_student(s.student_id)))
  with check (exists (select 1 from public.workout_sessions s join public.students st on st.id = s.student_id
    where s.id = session_id and (st.personal_id = (select auth.uid()) or
      (st.user_id = (select auth.uid()) and st.status = 'active' and st.consent_confirmed = true) or public.is_platform_admin())));
create or replace function private.can_access_student(sid uuid) returns boolean
language sql stable security definer set search_path = public
as $$ select private.is_platform_admin() or exists (select 1 from public.students s where s.id = sid
  and (s.personal_id = (select auth.uid()) or (s.user_id = (select auth.uid()) and s.status = 'active' and s.consent_confirmed = true))); $$;
revoke execute on function private.can_access_student(uuid) from public, anon;
grant execute on function private.can_access_student(uuid) to authenticated;
create or replace function private.claim_student_invite(p_code text) returns jsonb
language plpgsql security definer set search_path = public, extensions
as $$
declare inv public.student_invites%rowtype; st public.students%rowtype; old_org uuid; current_role public.atlas_role;
begin
  if auth.uid() is null then raise exception 'Faça login antes de usar o convite.'; end if;
  select role, organization_id into current_role, old_org from public.profiles where id = auth.uid();
  if current_role = 'admin' then raise exception 'Uma conta administradora não pode ser vinculada como aluno.'; end if;
  select * into inv from public.student_invites where code_hash = encode(digest(lower(trim(p_code)), 'sha256'), 'hex')
    and used_at is null and expires_at > now() for update;
  if not found then raise exception 'Convite inválido, expirado ou já utilizado.'; end if;
  select * into st from public.students where id = inv.student_id for update;
  if st.user_id is not null then raise exception 'Este convite já foi utilizado.'; end if;
  update public.profiles set role = 'student', organization_id = st.organization_id,
    full_name = coalesce(nullif(full_name, ''), st.full_name) where id = auth.uid();
  update public.students set user_id = auth.uid(), status = 'active', consent_confirmed = true, consent_confirmed_at = now() where id = st.id;
  insert into public.memberships(organization_id, user_id, role) values (st.organization_id, auth.uid(), 'student')
    on conflict (organization_id, user_id) do update set role = 'student';
  update public.student_invites set used_at = now() where id = inv.id;
  if old_org is not null and old_org <> st.organization_id then
    delete from public.memberships where organization_id = old_org and user_id = auth.uid();
    delete from public.organizations where id = old_org and owner_id = auth.uid();
  end if;
  return jsonb_build_object('student_id', st.id, 'organization_id', st.organization_id);
end;
$$;
