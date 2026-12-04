-- Rechnungs-PDFs zu Bestellungen. Nach lager_orders.sql im Supabase SQL Editor ausführen (kann erneut ausgeführt werden).
alter table public.lager_orders add column if not exists invoices jsonb not null default '[]'::jsonb;

-- Privater Speicher: nur PDF, max. 10 MB, Zugriff nur über zeitlich begrenzte Links.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('lager-invoices', 'lager-invoices', false, 10485760, array['application/pdf'])
on conflict (id) do update set public = false, file_size_limit = 10485760, allowed_mime_types = array['application/pdf'];

-- Rechnungen sehen, hochladen und entfernen: nur Admin und Mitarbeiter.
drop policy if exists "invoices_select" on storage.objects;
create policy "invoices_select" on storage.objects for select to authenticated
  using (bucket_id = 'lager-invoices' and exists (select 1 from public.lager_profiles p where p.id = auth.uid() and p.role in ('admin','mitarbeiter')));
drop policy if exists "invoices_insert" on storage.objects;
create policy "invoices_insert" on storage.objects for insert to authenticated
  with check (bucket_id = 'lager-invoices' and exists (select 1 from public.lager_profiles p where p.id = auth.uid() and p.role in ('admin','mitarbeiter')));
drop policy if exists "invoices_delete" on storage.objects;
create policy "invoices_delete" on storage.objects for delete to authenticated
  using (bucket_id = 'lager-invoices' and exists (select 1 from public.lager_profiles p where p.id = auth.uid() and p.role in ('admin','mitarbeiter')));
