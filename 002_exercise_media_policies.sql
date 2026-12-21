-- Exercise media metadata and variation links. RLS protects these records even when no public bucket is configured.
create policy "exercise media read" on public.exercise_media for select to authenticated using (
  exists (select 1 from public.exercises e where e.id = exercise_id and
    (e.is_global or e.created_by = (select auth.uid()) or public.is_platform_admin() or public.is_org_member(e.organization_id)))
);
create policy "exercise media manage" on public.exercise_media for all to authenticated using (
  exists (select 1 from public.exercises e where e.id = exercise_id and
    (e.created_by = (select auth.uid()) or public.is_platform_admin()))
) with check (
  exists (select 1 from public.exercises e where e.id = exercise_id and
    (e.created_by = (select auth.uid()) or public.is_platform_admin()))
);
create policy "exercise variations read" on public.exercise_variations for select to authenticated using (
  exists (select 1 from public.exercises e where e.id = exercise_id and
    (e.is_global or e.created_by = (select auth.uid()) or public.is_platform_admin() or public.is_org_member(e.organization_id)))
);
create policy "exercise variations manage" on public.exercise_variations for all to authenticated using (
  exists (select 1 from public.exercises e where e.id = exercise_id and
    (e.created_by = (select auth.uid()) or public.is_platform_admin()))
) with check (
  exists (select 1 from public.exercises e where e.id = exercise_id and
    (e.created_by = (select auth.uid()) or public.is_platform_admin()))
);

