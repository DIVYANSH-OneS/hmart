-- PetPooja Hostel Mart - Supabase Schema & Realtime Setup
-- Run this in your Supabase SQL Editor before building with --dart-define keys.

create table if not exists public.products (
  id text primary key,
  name text not null,
  pack_label text not null,
  category text not null,
  buy_cost numeric(10, 2) not null check (buy_cost >= 0),
  sell_price numeric(10, 2) not null check (sell_price >= 0),
  stock_status text not null check (stock_status in ('in_stock', 'mid_week', 'sold_out')),
  buy_qty integer not null default 0 check (buy_qty >= 0),
  emoji text not null default '📦',
  sort_order integer not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.orders (
  id text primary key,
  student_name text not null,
  block text not null,
  room_number text not null,
  note text,
  items jsonb not null,
  subtotal numeric(10, 2) not null check (subtotal >= 0),
  delivery_fee numeric(10, 2) not null check (delivery_fee >= 0),
  total numeric(10, 2) not null check (total >= 0),
  status text not null default 'pending' check (status in ('pending', 'delivered')),
  created_at timestamptz not null default now()
);

-- Keep updated_at current on product edits
create or replace function public.set_updated_at()
returns trigger as $$
begin
  new.updated_at = now();
  return new;
end;
$$ language plpgsql;

drop trigger if exists trg_products_updated_at on public.products;
create trigger trg_products_updated_at
before update on public.products
for each row execute function public.set_updated_at();

-- Enable Realtime sync for both products and orders
alter publication supabase_realtime add table public.products;
alter publication supabase_realtime add table public.orders;

-- Row Level Security (MVP open anon access for shared hostel APK).
-- Note: For stricter production security, lock down product writes and order
-- reads/updates behind Supabase Auth or an Edge Function verified by owner PIN.
alter table public.products enable row level security;
alter table public.orders enable row level security;

drop policy if exists "Allow public read products" on public.products;
create policy "Allow public read products"
  on public.products for select
  to anon, authenticated
  using (true);

drop policy if exists "Allow public write products" on public.products;
create policy "Allow public write products"
  on public.products for all
  to anon, authenticated
  using (true)
  with check (true);

drop policy if exists "Allow public read orders" on public.orders;
create policy "Allow public read orders"
  on public.orders for select
  to anon, authenticated
  using (true);

drop policy if exists "Allow public insert orders" on public.orders;
create policy "Allow public insert orders"
  on public.orders for insert
  to anon, authenticated
  with check (true);

drop policy if exists "Allow public update orders" on public.orders;
create policy "Allow public update orders"
  on public.orders for update
  to anon, authenticated
  using (true)
  with check (true);
