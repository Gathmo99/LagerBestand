-- Tabelle für den Tab "Bestellungen". Im Supabase SQL Editor ausführen (kann gefahrlos erneut ausgeführt werden).
create table if not exists public.lager_orders (
  id text primary key,
  supplier text not null,
  items text not null,
  order_number text default '',
  order_date date,
  expected_date date,
  tracking_link text default '',
  status text not null default 'Bestellt' check (status in ('Bestellt','Unterwegs','Angekommen','Storniert')),
  note text default '',
  created_by_name text default '',
  received_at timestamptz,
  created_at timestamptz default now()
);

alter table public.lager_orders add column if not exists positions jsonb not null default '[]'::jsonb;
alter table public.lager_orders add column if not exists booked_at timestamptz;

alter table public.lager_orders enable row level security;

-- Lesen: alle angemeldeten Nutzer. Anlegen/Ändern: Admin und Mitarbeiter. Löschen: nur Admin.
drop policy if exists "orders_select" on public.lager_orders;
create policy "orders_select" on public.lager_orders for select to authenticated using (true);
drop policy if exists "orders_insert" on public.lager_orders;
create policy "orders_insert" on public.lager_orders for insert to authenticated
  with check (exists (select 1 from public.lager_profiles p where p.id = auth.uid() and p.role in ('admin','mitarbeiter')));
drop policy if exists "orders_update" on public.lager_orders;
create policy "orders_update" on public.lager_orders for update to authenticated
  using (exists (select 1 from public.lager_profiles p where p.id = auth.uid() and p.role in ('admin','mitarbeiter')))
  with check (exists (select 1 from public.lager_profiles p where p.id = auth.uid() and p.role in ('admin','mitarbeiter')));
drop policy if exists "orders_delete" on public.lager_orders;
create policy "orders_delete" on public.lager_orders for delete to authenticated
  using (exists (select 1 from public.lager_profiles p where p.id = auth.uid() and p.role = 'admin'));

-- Live-Aktualisierung bei anderen Nutzern
do $$ begin
  alter publication supabase_realtime add table public.lager_orders;
exception when duplicate_object then null;
end $$;
