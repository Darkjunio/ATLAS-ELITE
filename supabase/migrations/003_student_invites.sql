-- One-time invitation codes that securely attach a new Auth account to a student record.
create table public.student_invites (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references public.students(id) on delete cascade,
  created_by uuid not null references public.profiles(id) on delete cascade,
  code_hash text not null unique,
  expires_at timestamptz not null default now() + interval '14 days',
  used_at timestamptz,
  created_at timestamptz not null default now()
);
alter table public.student_invites enable row level security;
create policy "personal manages own invites" on public.student_invites
  for select to authenticated using (created_by = (select auth.uid()) or public.is_platform_admin());
create policy "personal creates own invites" on public.student_invites
  for insert to authenticated with check (
    created_by = (select auth.uid()) and exists (
      select 1 from public.students s
      where s.id = student_id and s.personal_id = (select auth.uid()) and s.user_id is null
    )
  );
create index student_invites_student_idx on public.student_invites(student_id);

create or replace function public.claim_student_invite(p_code text)
returns jsonb
language plpgsql
security definer
set search_path = public, extensions
as $$
declare
  inv public.student_invites%rowtype;
  st public.students%rowtype;
  old_org uuid;
  current_role public.atlas_role;
begin
  if auth.uid() is null then raise exception 'Faça login antes de usar o convite.'; end if;
  select role, organization_id into current_role, old_org from public.profiles where id = auth.uid();
  if current_role = 'admin' then raise exception 'Uma conta administradora não pode ser vinculada como aluno.'; end if;
  select * into inv from public.student_invites
  where code_hash = encode(digest(lower(trim(p_code)), 'sha256'), 'hex')
    and used_at is null and expires_at > now()
  for update;
  if not found then raise exception 'Convite inválido, expirado ou já utilizado.'; end if;
  select * into st from public.students where id = inv.student_id for update;
  if st.user_id is not null then raise exception 'Este convite já foi utilizado.'; end if;
  update public.profiles
    set role = 'student', organization_id = st.organization_id,
        full_name = coalesce(nullif(full_name, ''), st.full_name)
    where id = auth.uid();
  update public.students set user_id = auth.uid(), status = 'active' where id = st.id;
  insert into public.memberships(organization_id, user_id, role)
    values (st.organization_id, auth.uid(), 'student')
    on conflict (organization_id, user_id) do update set role = 'student';
  update public.student_invites set used_at = now() where id = inv.id;
  if old_org is not null and old_org <> st.organization_id then
    delete from public.memberships where organization_id = old_org and user_id = auth.uid();
    delete from public.organizations where id = old_org and owner_id = auth.uid();
  end if;
  return jsonb_build_object('student_id', st.id, 'organization_id', st.organization_id);
end;
$$;
revoke all on function public.claim_student_invite(text) from public, anon;
grant execute on function public.claim_student_invite(text) to authenticated;

create index workouts_student_status_idx on public.workouts(student_id, status);
create index assessments_student_date_idx on public.assessments(student_id, assessed_at desc);
