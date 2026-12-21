create or replace function private.claim_student_invite(p_code text) returns jsonb
language plpgsql security definer set search_path=public, extensions
as $$
declare inv public.student_invites%rowtype; st public.students%rowtype; old_org uuid; current_role public.atlas_role; consented boolean;
begin
  if auth.uid() is null then raise exception 'Faça login antes de usar o convite.'; end if;
  select role, organization_id into current_role, old_org from public.profiles where id = auth.uid();
  if current_role <> 'personal' then raise exception 'Esta conta já possui um perfil de aluno ou administrador. Use uma conta profissional nova para ativar o convite.'; end if;
  if exists (select 1 from public.students where personal_id = auth.uid()) then raise exception 'Esta conta já gerencia alunos. Use um e-mail separado para ativar o convite e preservar seu ambiente profissional.'; end if;
  select coalesce((raw_user_meta_data->>'sensitive_data_consent')::boolean, false) into consented from auth.users where id = auth.uid();
  if not consented then raise exception 'O consentimento para tratamento de dados é obrigatório para ativar o acesso do aluno.'; end if;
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
    delete from public.organizations where id = old_org and owner_id = auth.uid() and not exists (select 1 from public.memberships where organization_id = old_org);
  end if;
  return jsonb_build_object('student_id', st.id, 'organization_id', st.organization_id);
end;
$$;
