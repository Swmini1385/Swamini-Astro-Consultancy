-- Swamini Astro Consultancy Database Migration Schema
-- Paste this script directly into the Supabase SQL Editor to configure the database schema.

-- 1. Create Public User Metadata Profiles (linked to auth.users)
create table if not exists public.users (
  id uuid references auth.users on delete cascade primary key,
  email text not null,
  role text default 'consultant',
  created_at timestamp with time zone default timezone('utc'::text, now()) not null
);

-- Enable RLS for users
alter table public.users enable row level security;

-- Policies for users
create policy "Users can view their own profile metadata" on public.users
  for select using (auth.uid() = id);

create policy "Users can update their own profile metadata" on public.users
  for update using (auth.uid() = id);

-- 2. Create Kundalis Profiles table (replaces local storage saved horoscopes)
create table if not exists public.kundalis (
  id uuid default gen_random_uuid() primary key,
  user_id uuid references auth.users on delete cascade not null,
  name text not null,
  gender text not null,
  date_str text not null,
  time_str text not null,
  place_str text not null,
  latitude numeric not null,
  longitude numeric not null,
  timezone numeric not null,
  created_at timestamp with time zone default timezone('utc'::text, now()) not null
);

-- Enable RLS for kundalis
alter table public.kundalis enable row level security;

-- Policies for kundalis
create policy "Users can create their own kundalis" on public.kundalis
  for insert with check (auth.uid() = user_id);

create policy "Users can view their own kundalis" on public.kundalis
  for select using (auth.uid() = user_id);

create policy "Users can update their own kundalis" on public.kundalis
  for update using (auth.uid() = user_id);

create policy "Users can delete their own kundalis" on public.kundalis
  for delete using (auth.uid() = user_id);

-- 3. Create PDF Reports metadata table (storage tracking)
create table if not exists public.pdf_reports (
  id uuid default gen_random_uuid() primary key,
  user_id uuid references auth.users on delete cascade not null,
  kundali_id uuid references public.kundalis on delete set null,
  client_name text not null,
  file_path text not null,
  file_url text not null,
  created_at timestamp with time zone default timezone('utc'::text, now()) not null
);

-- Enable RLS for pdf_reports
alter table public.pdf_reports enable row level security;

-- Policies for pdf_reports
create policy "Users can insert their own pdf reports" on public.pdf_reports
  for insert with check (auth.uid() = user_id);

create policy "Users can view their own pdf reports" on public.pdf_reports
  for select using (auth.uid() = user_id);

create policy "Users can update their own pdf reports" on public.pdf_reports
  for update using (auth.uid() = user_id);

create policy "Users can delete their own pdf reports" on public.pdf_reports
  for delete using (auth.uid() = user_id);

-- 4. Create Mantra Sadhana configurations table
create table if not exists public.mantra_sadhana (
  id uuid default gen_random_uuid() primary key,
  user_id uuid references auth.users on delete cascade not null,
  kundali_id uuid references public.kundalis on delete cascade not null,
  selected_mantras text[] not null,
  updated_at timestamp with time zone default timezone('utc'::text, now()) not null
);

-- Enable RLS for mantra_sadhana
alter table public.mantra_sadhana enable row level security;

-- Policies for mantra_sadhana
create policy "Users can manage their own mantra sadhana configurations" on public.mantra_sadhana
  for all using (auth.uid() = user_id);

-- 5. Create Shanti Pujan configurations table
create table if not exists public.shanti_pujan (
  id uuid default gen_random_uuid() primary key,
  user_id uuid references auth.users on delete cascade not null,
  kundali_id uuid references public.kundalis on delete cascade not null,
  selected_pujas text[] not null,
  updated_at timestamp with time zone default timezone('utc'::text, now()) not null
);

-- Enable RLS for shanti_pujan
alter table public.shanti_pujan enable row level security;

-- Policies for shanti_pujan
create policy "Users can manage their own shanti pujan configurations" on public.shanti_pujan
  for all using (auth.uid() = user_id);

-- 6. Create Payments transactions placeholder table
create table if not exists public.payments (
  id uuid default gen_random_uuid() primary key,
  user_id uuid references auth.users on delete cascade not null,
  amount numeric not null,
  status text not null,
  transaction_id text,
  created_at timestamp with time zone default timezone('utc'::text, now()) not null
);

-- Enable RLS for public.payments
alter table public.payments enable row level security;

-- Policies for payments
create policy "Users can view their own payment transactions" on public.payments
  for select using (auth.uid() = user_id);

create policy "Users can record their own payment transactions" on public.payments
  for insert with check (auth.uid() = user_id);

-- 6a. Create Customers table (for consultant client registry)
create table if not exists public.customers (
  id uuid default gen_random_uuid() primary key,
  user_id uuid references auth.users on delete cascade not null,
  name text not null,
  phone text,
  email text,
  address text,
  notes text,
  created_at timestamp with time zone default timezone('utc'::text, now()) not null
);

-- Enable RLS for customers
alter table public.customers enable row level security;

-- Policies for customers
create policy "Users can manage their own customers" on public.customers
  for all using (auth.uid() = user_id);

-- 6b. Create Horoscope Reports table
create table if not exists public.horoscope_reports (
  id uuid default gen_random_uuid() primary key,
  user_id uuid references auth.users on delete cascade not null,
  customer_id uuid references public.customers on delete cascade,
  title text not null,
  notes text,
  predictions jsonb,
  created_at timestamp with time zone default timezone('utc'::text, now()) not null
);

-- Enable RLS for horoscope_reports
alter table public.horoscope_reports enable row level security;

-- Policies for horoscope_reports
create policy "Users can manage their own horoscope reports" on public.horoscope_reports
  for all using (auth.uid() = user_id);

-- 7. Create Settings table for consultant preferences
create table if not exists public.settings (
  id uuid default gen_random_uuid() primary key,
  user_id uuid references auth.users on delete cascade unique not null,
  default_language text default 'mr',
  default_city text default 'Mumbai',
  created_at timestamp with time zone default timezone('utc'::text, now()) not null
);

-- Enable RLS for settings
alter table public.settings enable row level security;

-- Policies for settings
create policy "Users can manage their own settings configuration" on public.settings
  for all using (auth.uid() = user_id);

-- 8. Create trigger to automatically insert a profile row in public.users on signup
create or replace function public.handle_new_user()
returns trigger as $$
begin
  insert into public.users (id, email)
  values (new.id, new.email);
  return new;
end;
$$ language plpgsql security definer;

-- Drop trigger if exists, then create it
drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute procedure public.handle_new_user();

-- 9. Storage Bucket Policies (Storage buckets are configured in the dashboard or SQL API)
-- To enable the 'kundali-pdfs' storage bucket:
-- Ensure you create a bucket named 'kundali-pdfs' in Supabase Storage.
-- Once created, execute the following policies (uncomment if running in SQL editor):
/*
create policy "Authenticated users can upload PDFs" on storage.objects
  for insert with check (bucket_id = 'kundali-pdfs' and auth.role() = 'authenticated');

create policy "Authenticated users can read PDFs" on storage.objects
  for select using (bucket_id = 'kundali-pdfs' and auth.role() = 'authenticated');

create policy "Authenticated users can delete PDFs" on storage.objects
  for delete using (bucket_id = 'kundali-pdfs' and auth.role() = 'authenticated');
*/
