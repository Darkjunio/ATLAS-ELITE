create table public.privacy_consents (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  consent_type text not null check (consent_type in ('terms','sensitive_data')),
  version text not null,
  consent_text text not null,
  accepted_at timestamptz not null default now(),
  unique (user_id, consent_type, version)
);
create table public.privacy_requests (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  request_type text not null check (request_type in ('access','export','correction','deletion','other')),
  details text not null default '',
  status text not null default 'open' check (status in ('open','in_review','completed','rejected')),
  handled_by uuid references public.profiles(id) on delete set null,
  response text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
alter table public.privacy_consents enable row level security;
alter table public.privacy_requests enable row level security;
grant select, insert on public.privacy_consents to authenticated;
grant select, insert, update on public.privacy_requests to authenticated;
create policy "privacy consents read own admin" on public.privacy_consents for select to authenticated
  using (user_id = (select auth.uid()) or public.is_platform_admin());
create policy "privacy consents insert own" on public.privacy_consents for insert to authenticated
  with check (user_id = (select auth.uid()));
create policy "privacy requests read own admin" on public.privacy_requests for select to authenticated
  using (user_id = (select auth.uid()) or public.is_platform_admin());
create policy "privacy requests insert own" on public.privacy_requests for insert to authenticated
  with check (user_id = (select auth.uid()));
create policy "privacy requests admin update" on public.privacy_requests for update to authenticated
  using (public.is_platform_admin()) with check (public.is_platform_admin());

create or replace function public.handle_new_user() returns trigger
language plpgsql security definer set search_path=public
as $$
begin
  insert into public.profiles(id, full_name, role)
  values (new.id, coalesce(new.raw_user_meta_data->>'full_name', 'Novo usuário'), 'personal');
  if new.raw_user_meta_data->>'terms_accepted' = 'true' then
    insert into public.privacy_consents(user_id, consent_type, version, consent_text)
    values (new.id, 'terms', '2026-12-v1', 'Aceite dos Termos de Uso e da Política de Privacidade do ATLAS ELITE.')
    on conflict (user_id, consent_type, version) do nothing;
  end if;
  if new.raw_user_meta_data->>'sensitive_data_consent' = 'true' then
    insert into public.privacy_consents(user_id, consent_type, version, consent_text)
    values (new.id, 'sensitive_data', '2026-12-v1', 'Consentimento explícito para tratamento de dados de avaliação física e informações necessárias à prescrição e ao acompanhamento do treinamento.')
    on conflict (user_id, consent_type, version) do nothing;
  end if;
  return new;
end;
$$;
revoke all on function public.handle_new_user() from public, anon, authenticated;
