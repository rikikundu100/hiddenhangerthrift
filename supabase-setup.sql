-- Hidden Hanger catalogue: run this whole script in Supabase > SQL Editor.
create extension if not exists pgcrypto;
create table if not exists public.products (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references auth.users(id) on delete cascade,
  title text not null,
  price numeric(10,2) not null default 0 check (price >= 0),
  category text not null check (category in ('women','men','unisex')),
  size text default '',
  fabric text default '',
  condition text default 'Very good',
  measurements text default '',
  tag text default 'ONE ONLY',
  description text not null,
  images text[] not null default '{}',
  status text not null default 'draft' check (status in ('draft','published','sold_out')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index if not exists products_status_created_idx on public.products(status, created_at desc);
alter table public.products enable row level security;
drop policy if exists "Public can view published and sold out products" on public.products;
create policy "Public can view published and sold out products" on public.products for select using (status in ('published','sold_out'));
drop policy if exists "Owner can view own products" on public.products;
create policy "Owner can view own products" on public.products for select to authenticated using (auth.uid() = owner_id);
drop policy if exists "Owner can insert own products" on public.products;
create policy "Owner can insert own products" on public.products for insert to authenticated with check (auth.uid() = owner_id);
drop policy if exists "Owner can update own products" on public.products;
create policy "Owner can update own products" on public.products for update to authenticated using (auth.uid() = owner_id) with check (auth.uid() = owner_id);
drop policy if exists "Owner can delete own products" on public.products;
create policy "Owner can delete own products" on public.products for delete to authenticated using (auth.uid() = owner_id);
-- Public image bucket; product records remain protected by table RLS.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('product-images','product-images',true,10485760,array['image/jpeg','image/png','image/webp'])
on conflict (id) do update set public = true, file_size_limit = 10485760, allowed_mime_types = array['image/jpeg','image/png','image/webp'];
drop policy if exists "Public can view product images" on storage.objects;
create policy "Public can view product images" on storage.objects for select using (bucket_id = 'product-images');
drop policy if exists "Owner can upload product images to own folder" on storage.objects;
create policy "Owner can upload product images to own folder" on storage.objects for insert to authenticated with check (bucket_id = 'product-images' and (storage.foldername(name))[1] = auth.uid()::text);
drop policy if exists "Owner can update own product images" on storage.objects;
create policy "Owner can update own product images" on storage.objects for update to authenticated using (bucket_id = 'product-images' and (storage.foldername(name))[1] = auth.uid()::text) with check (bucket_id = 'product-images' and (storage.foldername(name))[1] = auth.uid()::text);
drop policy if exists "Owner can delete own product images" on storage.objects;
create policy "Owner can delete own product images" on storage.objects for delete to authenticated using (bucket_id = 'product-images' and (storage.foldername(name))[1] = auth.uid()::text);


-- Customer reviews uploaded manually by the owner (photos from Instagram/WhatsApp).
create table if not exists public.customer_reviews (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references auth.users(id) on delete cascade,
  customer_name text not null default 'Hidden Hanger customer',
  product_name text default '',
  review_text text not null,
  rating integer not null default 5 check (rating between 1 and 5),
  image_url text not null,
  status text not null default 'draft' check (status in ('draft','published')),
  created_at timestamptz not null default now()
);
create index if not exists customer_reviews_public_idx on public.customer_reviews(status, created_at desc);
alter table public.customer_reviews enable row level security;
drop policy if exists "Public can view published customer reviews" on public.customer_reviews;
create policy "Public can view published customer reviews" on public.customer_reviews for select using (status = 'published');
drop policy if exists "Owner can view own customer reviews" on public.customer_reviews;
create policy "Owner can view own customer reviews" on public.customer_reviews for select to authenticated using (auth.uid() = owner_id);
drop policy if exists "Owner can insert own customer reviews" on public.customer_reviews;
create policy "Owner can insert own customer reviews" on public.customer_reviews for insert to authenticated with check (auth.uid() = owner_id);
drop policy if exists "Owner can update own customer reviews" on public.customer_reviews;
create policy "Owner can update own customer reviews" on public.customer_reviews for update to authenticated using (auth.uid() = owner_id) with check (auth.uid() = owner_id);
drop policy if exists "Owner can delete own customer reviews" on public.customer_reviews;
create policy "Owner can delete own customer reviews" on public.customer_reviews for delete to authenticated using (auth.uid() = owner_id);


-- Owner-managed website images (homepage hero, moodboard, story image and logo).
create table if not exists public.site_media (
  media_key text primary key check (media_key in ('hero','mood1','mood2','mood3','about','logo')),
  owner_id uuid not null references auth.users(id) on delete cascade,
  image_url text not null,
  updated_at timestamptz not null default now()
);
alter table public.site_media enable row level security;
drop policy if exists "Public can view website images" on public.site_media;
create policy "Public can view website images" on public.site_media for select using (true);
drop policy if exists "Owner can add website images" on public.site_media;
create policy "Owner can add website images" on public.site_media for insert to authenticated with check (auth.uid() = owner_id);
drop policy if exists "Owner can update website images" on public.site_media;
create policy "Owner can update website images" on public.site_media for update to authenticated using (auth.uid() = owner_id) with check (auth.uid() = owner_id);
drop policy if exists "Owner can delete website images" on public.site_media;
create policy "Owner can delete website images" on public.site_media for delete to authenticated using (auth.uid() = owner_id);
