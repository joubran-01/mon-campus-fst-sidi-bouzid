-- ============================================================
-- Mon Campus - Supabase setup (run this in Supabase SQL Editor)
-- ============================================================
-- 1) Creates a "profiles" table for role/group/club/device binding
-- 2) Secures it so each user can only read/update their own profile

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  email text not null,
  name text not null default '',
  role text not null default 'student',        -- student | admin | club
  group_id text not null default '',
  group_name text not null default '',
  club_id text not null default '',
  club_name text not null default '',
  club_logo_asset text not null default '',
  device_id text not null default '',
  email_verified boolean not null default false,
  created_at timestamptz not null default now()
);

alter table public.profiles enable row level security;

-- A logged-in user can read their own profile
drop policy if exists "profiles select own" on public.profiles;
create policy "profiles select own" on public.profiles
  for select using (auth.uid() = id);

-- A logged-in user can insert their own profile (used at registration)
drop policy if exists "profiles insert own" on public.profiles;
create policy "profiles insert own" on public.profiles
  for insert with check (auth.uid() = id);

-- A logged-in user can update their own profile (used for device binding)
drop policy if exists "profiles update own" on public.profiles;
create policy "profiles update own" on public.profiles
  for update using (auth.uid() = id);

-- Auto-create an empty profile when a new auth user is created
create or replace function public.handle_new_user()
returns trigger language plpgsql security definer as $$
begin
  insert into public.profiles (id, email, name, email_verified)
  values (new.id, new.email, coalesce(new.raw_user_meta_data->>'name',''), false)
  on conflict (id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute procedure public.handle_new_user();
