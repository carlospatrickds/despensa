-- Despensa: esquema inicial Supabase/PostgreSQL
-- Execute no SQL Editor do Supabase. RLS habilitado; acesso restrito aos membros da residência.
create extension if not exists pgcrypto;
create table if not exists public.households (
 id uuid primary key default gen_random_uuid(),
 name text not null,
 created_at timestamptz not null default now()
);
create table if not exists public.household_members (
 household_id uuid references public.households(id) on delete cascade,
 user_id uuid not null references auth.users(id) on delete cascade,
 role text not null default 'member' check (role in ('owner','member')),
 primary key(household_id,user_id)
);
create table if not exists public.markets (
 id uuid primary key default gen_random_uuid(),
 household_id uuid not null references public.households(id) on delete cascade,
 name text not null,
 created_at timestamptz not null default now()
);
create table if not exists public.products (
 id uuid primary key default gen_random_uuid(),
 household_id uuid not null references public.households(id) on delete cascade,
 name text not null,
 brand text,
 category text not null default 'Outros',
 base_unit text not null check(base_unit in ('kg','g','L','ml','un')),
 pack_size numeric(14,3) not null default 1,
 pack_unit text not null check(pack_unit in ('kg','g','L','ml','un')),
 min_stock numeric(14,3) not null default 0,
 barcode text,
 created_at timestamptz not null default now()
);
create table if not exists public.purchases (
 id uuid primary key default gen_random_uuid(),
 household_id uuid not null references public.households(id) on delete cascade,
 market_id uuid references public.markets(id),
 market_name text not null,
 purchased_at date not null,
 invoice_total numeric(14,2) not null default 0,
 source_file_path text,
 ai_status text not null default 'manual' check(ai_status in ('manual','pending','suggested','reviewed','error')),
 created_by uuid references auth.users(id),
 created_at timestamptz not null default now()
);
create table if not exists public.purchase_items (
 id uuid primary key default gen_random_uuid(),
 purchase_id uuid not null references public.purchases(id) on delete cascade,
 product_id uuid not null references public.products(id),
 description_original text,
 package_count numeric(14,3) not null,
 content_per_package numeric(14,3) not null,
 content_unit text not null check(content_unit in ('kg','g','L','ml','un')),
 normalized_quantity numeric(14,3) not null,
 base_unit text not null,
 unit_price numeric(14,2) not null default 0,
 line_total numeric(14,2) not null default 0,
 ai_confidence numeric(5,4),
 reviewed boolean not null default false
);
create table if not exists public.stock_movements (
 id uuid primary key default gen_random_uuid(),
 household_id uuid not null references public.households(id) on delete cascade,
 product_id uuid not null references public.products(id),
 purchase_item_id uuid references public.purchase_items(id),
 movement_type text not null check(movement_type in ('purchase','consumption','loss','adjustment')),
 quantity_delta numeric(14,3) not null,
 unit text not null,
 unit_cost numeric(14,4),
 market_name text,
 note text,
 moved_at date not null default current_date,
 created_by uuid references auth.users(id),
 created_at timestamptz not null default now()
);
create index if not exists idx_products_household on public.products(household_id);
create index if not exists idx_purchases_household_date on public.purchases(household_id,purchased_at);
create index if not exists idx_movements_household_date on public.stock_movements(household_id,moved_at);
create or replace view public.stock_balances as
 select household_id,product_id,unit,sum(quantity_delta) as balance
 from public.stock_movements group by household_id,product_id,unit;

-- Helper: usuário só acessa registros de residências das quais é membro.
create or replace function public.is_household_member(hid uuid)
returns boolean language sql stable security definer set search_path=public
as $$ select exists(select 1 from public.household_members hm where hm.household_id=hid and hm.user_id=auth.uid()); $$;

alter table public.households enable row level security;
alter table public.household_members enable row level security;
alter table public.markets enable row level security;
alter table public.products enable row level security;
alter table public.purchases enable row level security;
alter table public.purchase_items enable row level security;
alter table public.stock_movements enable row level security;

create policy "household members can read households" on public.households for select using(public.is_household_member(id));
create policy "members can read memberships" on public.household_members for select using(public.is_household_member(household_id));
create policy "members manage markets" on public.markets for all using(public.is_household_member(household_id)) with check(public.is_household_member(household_id));
create policy "members manage products" on public.products for all using(public.is_household_member(household_id)) with check(public.is_household_member(household_id));
create policy "members manage purchases" on public.purchases for all using(public.is_household_member(household_id)) with check(public.is_household_member(household_id));
create policy "members manage movements" on public.stock_movements for all using(public.is_household_member(household_id)) with check(public.is_household_member(household_id));
create policy "purchase items through household purchase" on public.purchase_items for all
using(exists(select 1 from public.purchases p where p.id=purchase_id and public.is_household_member(p.household_id)))
with check(exists(select 1 from public.purchases p where p.id=purchase_id and public.is_household_member(p.household_id)));

-- IMPORTANTE: políticas de INSERT de household e membership precisam de fluxo de criação
-- controlado (RPC/Edge Function) para evitar que um usuário se associe a qualquer residência.
