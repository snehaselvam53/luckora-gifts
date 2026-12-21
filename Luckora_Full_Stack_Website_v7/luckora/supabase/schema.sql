create extension if not exists pgcrypto;

create table if not exists public.orders (
  id uuid primary key default gen_random_uuid(),
  sender_name text not null check (char_length(sender_name) <= 100),
  recipient_name text not null check (char_length(recipient_name) <= 100),
  customer_email text not null check (char_length(customer_email) <= 200),
  customer_contact text not null check (char_length(customer_contact) <= 100),
  occasion text not null,
  template_id text not null,
  package_name text not null,
  message text check (char_length(message) <= 3000),
  photo_urls text[] not null default '{}',
  payment_status text not null default 'pending' check (payment_status in ('pending','paid','failed','refunded')),
  status text not null default 'new' check (status in ('new','in_progress','completed','cancelled')),
  created_at timestamptz not null default now()
);

create table if not exists public.gifts (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null unique references public.orders(id) on delete cascade,
  slug text not null unique,
  title text not null,
  message text,
  reveal_text text,
  photo_urls text[] not null default '{}',
  template_id text,
  meet_date date,
  published boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create or replace function public.is_luckora_admin()
returns boolean language sql stable as $$
  select coalesce((auth.jwt() -> 'app_metadata' ->> 'role') = 'admin', false);
$$;

alter table public.orders enable row level security;
alter table public.gifts enable row level security;

-- Remove policies from the older starter if you ran it before.
drop policy if exists "public can create orders" on public.orders;
drop policy if exists "public can read published gifts" on public.gifts;
drop policy if exists "allow customer photo uploads" on storage.objects;
drop policy if exists "public can view gift photos" on storage.objects;

-- Customers can only create NEW, UNPAID orders. They cannot read orders back.
create policy "public can create unpaid orders" on public.orders
for insert to anon, authenticated
with check (payment_status = 'pending' and status = 'new');

create policy "admin can manage orders" on public.orders
for all to authenticated using (public.is_luckora_admin()) with check (public.is_luckora_admin());

-- Gifts: only the admin touches the table. Nobody can list gifts.
create policy "admin can manage gifts" on public.gifts
for all to authenticated using (public.is_luckora_admin()) with check (public.is_luckora_admin());

-- Recipients get ONE published gift, and only if they know its exact slug.
create or replace function public.get_gift(p_slug text)
returns table(title text, message text, reveal_text text, photo_urls text[], template_id text, meet_date date)
language sql security definer set search_path = public as $$
  select g.title, g.message, g.reveal_text, g.photo_urls, g.template_id, g.meet_date
  from public.gifts g where g.slug = p_slug and g.published = true limit 1;
$$;
revoke all on function public.get_gift(text) from public;
grant execute on function public.get_gift(text) to anon, authenticated;

-- Storage: create a PUBLIC bucket named luckora-uploads. Photo files get long random
-- names, so they open only through the gift page. Only the admin can upload.
create policy "admin can upload gift photos" on storage.objects
for insert to authenticated
with check (bucket_id = 'luckora-uploads' and (storage.foldername(name))[1] = 'gifts' and public.is_luckora_admin());
