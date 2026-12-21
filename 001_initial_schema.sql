-- ATLAS ELITE initial schema. Run in Supabase SQL Editor.
create extension if not exists pgcrypto;
create type public.atlas_role as enum ('admin','personal','student');
create table public.organizations (
 id uuid primary key default gen_random_uuid(), name text not null, owner_id uuid, created_at timestamptz not null default now()
);
create table public.profiles (
 id uuid primary key references auth.users(id) on delete cascade, full_name text, role public.atlas_role not null default 'personal', organization_id uuid references public.organizations(id) on delete set null, created_at timestamptz not null default now()
);
alter table public.organizations add constraint organizations_owner_fk foreign key(owner_id) references public.profiles(id) on delete set null;
create table public.memberships (
 id uuid primary key default gen_random_uuid(), organization_id uuid not null references public.organizations(id) on delete cascade, user_id uuid not null references public.profiles(id) on delete cascade, role public.atlas_role not null, created_at timestamptz not null default now(), unique(organization_id,user_id)
);
create table public.students (
 id uuid primary key default gen_random_uuid(), organization_id uuid references public.organizations(id) on delete cascade, personal_id uuid not null references public.profiles(id) on delete cascade, user_id uuid unique references public.profiles(id) on delete set null, full_name text not null, email text, goal text, status text not null default 'active' check(status in ('active','inactive','pending')), created_at timestamptz not null default now()
);
create table public.exercises (
 id uuid primary key default gen_random_uuid(), organization_id uuid references public.organizations(id) on delete cascade, created_by uuid references public.profiles(id) on delete set null, name text not null, muscle_group text not null, equipment text not null default 'Não informado', level text not null default 'Iniciante', movement text not null default 'Não informado', description text not null default '', instructions text not null default '', is_global boolean not null default false, source text, license text, created_at timestamptz not null default now()
);
create index exercises_name_idx on public.exercises using gin(to_tsvector('portuguese', name || ' ' || muscle_group || ' ' || equipment || ' ' || movement));
create table public.exercise_media (
 id uuid primary key default gen_random_uuid(), exercise_id uuid not null references public.exercises(id) on delete cascade, media_type text not null check(media_type in ('image','video')), storage_path text not null, alt_text text, source text, license text, created_at timestamptz not null default now()
);
create table public.exercise_variations (
 id uuid primary key default gen_random_uuid(), exercise_id uuid not null references public.exercises(id) on delete cascade, related_exercise_id uuid not null references public.exercises(id) on delete cascade, relation text not null default 'variation', unique(exercise_id,related_exercise_id)
);
create table public.workouts (
 id uuid primary key default gen_random_uuid(), organization_id uuid references public.organizations(id) on delete cascade, personal_id uuid not null references public.profiles(id) on delete cascade, student_id uuid not null references public.students(id) on delete cascade, name text not null, status text not null default 'draft' check(status in ('draft','published','archived')), start_date date, created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);
create table public.workout_days (
 id uuid primary key default gen_random_uuid(), workout_id uuid not null references public.workouts(id) on delete cascade, name text not null, day_order int not null default 0
);
create table public.workout_exercises (
 id uuid primary key default gen_random_uuid(), workout_day_id uuid not null references public.workout_days(id) on delete cascade, exercise_id uuid not null references public.exercises(id), exercise_order int not null default 0, sets int not null default 3, reps text not null default '10-12', rest_seconds int not null default 60, load text, cadence text, notes text, method text not null default 'Tradicional'
);
create table public.workout_sessions (
 id uuid primary key default gen_random_uuid(), workout_id uuid not null references public.workouts(id) on delete cascade, student_id uuid not null references public.students(id) on delete cascade, started_at timestamptz not null default now(), completed_at timestamptz, feedback text
);
create table public.exercise_sets (
 id uuid primary key default gen_random_uuid(), session_id uuid not null references public.workout_sessions(id) on delete cascade, workout_exercise_id uuid not null references public.workout_exercises(id) on delete cascade, set_number int not null, reps_completed int, load numeric, completed boolean not null default false
);
create table public.assessments (
 id uuid primary key default gen_random_uuid(), student_id uuid not null references public.students(id) on delete cascade, personal_id uuid not null references public.profiles(id) on delete cascade, assessed_at date not null default current_date, weight_kg numeric, height_cm numeric, body_fat_percent numeric, notes text, method text, created_at timestamptz not null default now()
);
create table public.measurements (
 id uuid primary key default gen_random_uuid(), assessment_id uuid not null references public.assessments(id) on delete cascade, name text not null, value numeric not null, unit text not null default 'cm'
);
create table public.plans (id uuid primary key default gen_random_uuid(), name text not null, price_cents int not null default 0, active boolean not null default true, limits jsonb not null default '{}'::jsonb);
create table public.subscriptions (id uuid primary key default gen_random_uuid(), organization_id uuid not null references public.organizations(id) on delete cascade, plan_id uuid references public.plans(id), status text not null default 'trial', provider text, provider_subscription_id text, current_period_end timestamptz, created_at timestamptz not null default now());
create table public.payments (id uuid primary key default gen_random_uuid(), subscription_id uuid references public.subscriptions(id) on delete set null, amount_cents int not null, status text not null, provider_reference text, created_at timestamptz not null default now());
create table public.notifications (id uuid primary key default gen_random_uuid(), user_id uuid not null references public.profiles(id) on delete cascade, title text not null, body text not null, read_at timestamptz, created_at timestamptz not null default now());
create table public.audit_logs (id uuid primary key default gen_random_uuid(), actor_id uuid references public.profiles(id) on delete set null, organization_id uuid references public.organizations(id) on delete set null, action text not null, entity text not null, entity_id uuid, metadata jsonb not null default '{}'::jsonb, created_at timestamptz not null default now());

create or replace function public.is_platform_admin() returns boolean language sql stable security definer set search_path=public as $$ select exists(select 1 from public.profiles where id=auth.uid() and role='admin'); $$;
create or replace function public.is_org_member(org uuid) returns boolean language sql stable security definer set search_path=public as $$ select public.is_platform_admin() or exists(select 1 from public.memberships where organization_id=org and user_id=auth.uid()); $$;
create or replace function public.can_access_student(sid uuid) returns boolean language sql stable security definer set search_path=public as $$ select public.is_platform_admin() or exists(select 1 from public.students s where s.id=sid and (s.personal_id=auth.uid() or s.user_id=auth.uid() or public.is_org_member(s.organization_id))); $$;

alter table public.organizations enable row level security; alter table public.profiles enable row level security; alter table public.memberships enable row level security; alter table public.students enable row level security; alter table public.exercises enable row level security; alter table public.exercise_media enable row level security; alter table public.exercise_variations enable row level security; alter table public.workouts enable row level security; alter table public.workout_days enable row level security; alter table public.workout_exercises enable row level security; alter table public.workout_sessions enable row level security; alter table public.exercise_sets enable row level security; alter table public.assessments enable row level security; alter table public.measurements enable row level security; alter table public.plans enable row level security; alter table public.subscriptions enable row level security; alter table public.payments enable row level security; alter table public.notifications enable row level security; alter table public.audit_logs enable row level security;

create policy "profiles read self or admin" on public.profiles for select using (id=auth.uid() or public.is_platform_admin() or public.is_org_member(organization_id));
create policy "profiles update self" on public.profiles for update using(id=auth.uid()) with check(id=auth.uid() and role=(select p.role from public.profiles p where p.id=auth.uid()));
create policy "org read members" on public.organizations for select using(public.is_org_member(id));
create policy "org owner create" on public.organizations for insert with check(owner_id=auth.uid());
create policy "membership read" on public.memberships for select using(user_id=auth.uid() or public.is_platform_admin() or public.is_org_member(organization_id));
create policy "membership admin manage" on public.memberships for all using(public.is_platform_admin()) with check(public.is_platform_admin());
create policy "students read" on public.students for select using(public.is_platform_admin() or personal_id=auth.uid() or user_id=auth.uid() or public.is_org_member(organization_id));
create policy "students personal insert" on public.students for insert with check(personal_id=auth.uid() and exists(select 1 from public.profiles p where p.id=auth.uid() and p.role in ('personal','admin')));
create policy "students personal update" on public.students for update using(public.is_platform_admin() or personal_id=auth.uid()) with check(public.is_platform_admin() or personal_id=auth.uid());
create policy "students personal delete" on public.students for delete using(public.is_platform_admin() or personal_id=auth.uid());
create policy "exercises read global or own" on public.exercises for select using(is_global or created_by=auth.uid() or public.is_platform_admin() or public.is_org_member(organization_id));
create policy "exercises insert own" on public.exercises for insert with check(created_by=auth.uid() and not is_global);
create policy "exercises update own" on public.exercises for update using(created_by=auth.uid() or public.is_platform_admin()) with check((created_by=auth.uid() and not is_global) or public.is_platform_admin());
create policy "exercises admin delete" on public.exercises for delete using(created_by=auth.uid() or public.is_platform_admin());
create policy "workouts access" on public.workouts for select using(public.is_platform_admin() or personal_id=auth.uid() or public.can_access_student(student_id));
create policy "workouts personal insert" on public.workouts for insert with check(personal_id=auth.uid() and public.can_access_student(student_id));
create policy "workouts personal update" on public.workouts for update using(personal_id=auth.uid() or public.is_platform_admin()) with check(personal_id=auth.uid() or public.is_platform_admin());
create policy "workouts personal delete" on public.workouts for delete using(personal_id=auth.uid() or public.is_platform_admin());
create policy "workout days access" on public.workout_days for all using(exists(select 1 from public.workouts w where w.id=workout_id and (w.personal_id=auth.uid() or public.can_access_student(w.student_id)))) with check(exists(select 1 from public.workouts w where w.id=workout_id and (w.personal_id=auth.uid() or public.can_access_student(w.student_id))));
create policy "workout exercises access" on public.workout_exercises for all using(exists(select 1 from public.workout_days d join public.workouts w on w.id=d.workout_id where d.id=workout_day_id and (w.personal_id=auth.uid() or public.can_access_student(w.student_id)))) with check(exists(select 1 from public.workout_days d join public.workouts w on w.id=d.workout_id where d.id=workout_day_id and (w.personal_id=auth.uid() or public.can_access_student(w.student_id))));
create policy "sessions access" on public.workout_sessions for all using(public.can_access_student(student_id)) with check(public.can_access_student(student_id));
create policy "sets access" on public.exercise_sets for all using(exists(select 1 from public.workout_sessions s where s.id=session_id and public.can_access_student(s.student_id))) with check(exists(select 1 from public.workout_sessions s where s.id=session_id and public.can_access_student(s.student_id)));
create policy "assessments access" on public.assessments for all using(public.is_platform_admin() or personal_id=auth.uid() or public.can_access_student(student_id)) with check(public.is_platform_admin() or personal_id=auth.uid());
create policy "measurements access" on public.measurements for all using(exists(select 1 from public.assessments a where a.id=assessment_id and (a.personal_id=auth.uid() or public.can_access_student(a.student_id)))) with check(exists(select 1 from public.assessments a where a.id=assessment_id and (a.personal_id=auth.uid() or public.is_platform_admin())));
create policy "plans public read" on public.plans for select using(active or public.is_platform_admin());
create policy "plans admin manage" on public.plans for all using(public.is_platform_admin()) with check(public.is_platform_admin());
create policy "subscriptions org read" on public.subscriptions for select using(public.is_platform_admin() or public.is_org_member(organization_id));
create policy "subscriptions admin manage" on public.subscriptions for all using(public.is_platform_admin()) with check(public.is_platform_admin());
create policy "payments admin or org" on public.payments for select using(public.is_platform_admin() or exists(select 1 from public.subscriptions s where s.id=subscription_id and public.is_org_member(s.organization_id)));
create policy "notifications own" on public.notifications for all using(user_id=auth.uid() or public.is_platform_admin()) with check(user_id=auth.uid() or public.is_platform_admin());
create policy "audit admin read" on public.audit_logs for select using(public.is_platform_admin() or actor_id=auth.uid());
create policy "audit insert actor" on public.audit_logs for insert with check(actor_id=auth.uid());

-- New auth users receive a profile. Role remains personal by default; admin role must be granted manually.
create or replace function public.handle_new_user() returns trigger language plpgsql security definer set search_path=public as $$ begin insert into public.profiles(id,full_name,role) values(new.id,coalesce(new.raw_user_meta_data->>'full_name','Novo usuário'),'personal'); return new; end; $$;
create trigger on_auth_user_created after insert on auth.users for each row execute procedure public.handle_new_user();

-- Provision a private organization and membership for each new personal account.
create or replace function public.provision_personal_workspace() returns trigger language plpgsql security definer set search_path=public as $$
declare org_id uuid;
begin
 if new.role='personal' and new.organization_id is null then
  insert into public.organizations(name,owner_id) values(coalesce(new.full_name,'Personal') || ' — Studio',new.id) returning id into org_id;
  update public.profiles set organization_id=org_id where id=new.id;
  insert into public.memberships(organization_id,user_id,role) values(org_id,new.id,'personal');
 end if;
 return new;
end; $$;
create trigger on_personal_profile_created after insert on public.profiles for each row execute procedure public.provision_personal_workspace();

insert into public.exercises(name,muscle_group,equipment,level,movement,description,instructions,is_global,source,license) values
('Supino reto com barra','Peitoral; tríceps; deltoide anterior','Barra e banco','Intermediário','Empurrar horizontal','Movimento composto de empurrar horizontal.','Deite no banco, estabilize os pés e escápulas, desça a barra com controle até a região média do peito e empurre mantendo estabilidade. Ajuste amplitude e carga à capacidade individual.',true,'Conteúdo editorial ATLAS','Texto original ATLAS'),
('Agachamento livre','Quadríceps; glúteos','Barra','Intermediário','Agachar','Padrão de agachamento com barra.','Posicione a barra de forma segura, estabilize o tronco, flexione quadris e joelhos até uma amplitude controlada e retorne sem perder alinhamento.',true,'Conteúdo editorial ATLAS','Texto original ATLAS'),
('Puxada frontal','Costas; bíceps','Polia alta','Iniciante','Puxar vertical','Puxada vertical na polia alta.','Segure a barra, estabilize o tronco e puxe em direção à parte superior do peito sem embalar o corpo.',true,'Conteúdo editorial ATLAS','Texto original ATLAS'),
('Elevação lateral com halteres','Deltoide lateral','Halteres','Iniciante','Abdução de ombro','Exercício de isolamento para deltoide lateral.','Eleve os halteres lateralmente até uma amplitude confortável, mantendo controle e evitando impulso.',true,'Conteúdo editorial ATLAS','Texto original ATLAS'),
('Levantamento terra romeno','Posteriores de coxa; glúteos','Halteres ou barra','Intermediário','Dobradiça de quadril','Ênfase na cadeia posterior.','Leve o quadril para trás, mantenha a coluna neutra e desça a carga próxima às pernas até onde a mobilidade permitir.',true,'Conteúdo editorial ATLAS','Texto original ATLAS'),
('Prancha frontal','Core','Peso corporal','Iniciante','Estabilização','Exercício isométrico de estabilidade do tronco.','Apoie antebraços e pés, alinhe o corpo e mantenha a respiração sem deixar o quadril cair.',true,'Conteúdo editorial ATLAS','Texto original ATLAS');

-- Tighten profile role changes and keep student-facing workout detail read-only.
create or replace function public.current_profile_role() returns public.atlas_role language sql stable security definer set search_path=public as $$ select role from public.profiles where id=auth.uid(); $$;
drop policy if exists "profiles update self" on public.profiles;
create policy "profiles update self without role escalation" on public.profiles for update using(id=auth.uid() or public.is_platform_admin()) with check(public.is_platform_admin() or (id=auth.uid() and role=public.current_profile_role()));
drop policy if exists "workout days access" on public.workout_days;
create policy "workout days read access" on public.workout_days for select using(exists(select 1 from public.workouts w where w.id=workout_id and (w.personal_id=auth.uid() or public.can_access_student(w.student_id))));
create policy "workout days personal manage" on public.workout_days for all using(exists(select 1 from public.workouts w where w.id=workout_id and (w.personal_id=auth.uid() or public.is_platform_admin()))) with check(exists(select 1 from public.workouts w where w.id=workout_id and (w.personal_id=auth.uid() or public.is_platform_admin())));
drop policy if exists "workout exercises access" on public.workout_exercises;
create policy "workout exercises read access" on public.workout_exercises for select using(exists(select 1 from public.workout_days d join public.workouts w on w.id=d.workout_id where d.id=workout_day_id and (w.personal_id=auth.uid() or public.can_access_student(w.student_id))));
create policy "workout exercises personal manage" on public.workout_exercises for all using(exists(select 1 from public.workout_days d join public.workouts w on w.id=d.workout_id where d.id=workout_day_id and (w.personal_id=auth.uid() or public.is_platform_admin()))) with check(exists(select 1 from public.workout_days d join public.workouts w on w.id=d.workout_id where d.id=workout_day_id and (w.personal_id=auth.uid() or public.is_platform_admin())));
