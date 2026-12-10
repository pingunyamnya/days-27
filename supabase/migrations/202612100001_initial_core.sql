-- MY LIFE 2027 · Initial core schema
-- Run this migration in Supabase SQL Editor after creating the project.
create extension if not exists pgcrypto;

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  email text,
  nickname text not null default '나의 작은 우주',
  avatar_path text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.user_settings (
  user_id uuid primary key references auth.users(id) on delete cascade,
  theme text not null default 'dark-purple',
  start_year integer not null default 2027,
  timezone text not null default 'Asia/Seoul',
  dashboard_layout jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.diary_entries (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  entry_date date not null,
  title text not null default '',
  content text not null default '',
  mood text,
  weather text,
  gratitude text,
  achievement text,
  tomorrow_plan text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique(user_id, entry_date)
);

create table if not exists public.todos (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  title text not null,
  description text,
  completed boolean not null default false,
  priority text not null default 'normal' check (priority in ('low','normal','high')),
  due_date date,
  completed_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.projects (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  title text not null,
  description text,
  status text not null default 'active' check (status in ('active','completed','paused','archived')),
  start_date date,
  end_date date,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.project_tasks (
  id uuid primary key default gen_random_uuid(),
  project_id uuid not null references public.projects(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  title text not null,
  status text not null default 'todo' check (status in ('todo','doing','done','blocked')),
  priority text not null default 'normal' check (priority in ('low','normal','high')),
  weight numeric(8,2) not null default 1 check (weight > 0),
  due_date date,
  completed_at timestamptz,
  sort_order integer not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.calendar_events (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  title text not null,
  description text,
  event_type text not null default 'personal',
  start_at timestamptz not null,
  end_at timestamptz,
  all_day boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.dday_events (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  title text not null,
  target_date date not null,
  count_type text not null default 'remaining' check (count_type in ('remaining','elapsed')),
  repeat_yearly boolean not null default false,
  created_at timestamptz not null default now()
);

create table if not exists public.custom_boards (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  board_name text not null,
  icon text not null default 'notebook',
  color text not null default '#7851A9',
  schema jsonb not null default '{}'::jsonb,
  sort_order integer not null default 0,
  is_archived boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.board_posts (
  id uuid primary key default gen_random_uuid(),
  board_id uuid not null references public.custom_boards(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  title text not null,
  content text not null default '',
  metadata jsonb not null default '{}'::jsonb,
  post_date date not null default current_date,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- Automatically create a profile row for each authenticated account.
create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = '' as $$
begin
  insert into public.profiles (id, email) values (new.id, new.email)
  on conflict (id) do update set email = excluded.email;
  insert into public.user_settings (user_id) values (new.id) on conflict (user_id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created after insert on auth.users
for each row execute procedure public.handle_new_user();

-- RLS: users can only access rows carrying their own auth.uid().
do $$
declare t text;
begin
  foreach t in array array['user_settings','diary_entries','todos','projects','project_tasks','calendar_events','dday_events','custom_boards','board_posts'] loop
    execute format('alter table public.%I enable row level security', t);
    execute format('drop policy if exists "Users manage own %I" on public.%I', t, t);
    execute format('create policy "Users manage own %I" on public.%I for all to authenticated using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()))', t, t);
  end loop;
end $$;

-- profiles uses id rather than user_id.
alter table public.profiles enable row level security;
drop policy if exists "Users manage own profiles" on public.profiles;
create policy "Users manage own profile" on public.profiles
for all to authenticated using (id = (select auth.uid())) with check (id = (select auth.uid()));

create index if not exists diary_entries_user_date_idx on public.diary_entries(user_id, entry_date desc);
create index if not exists todos_user_due_idx on public.todos(user_id, due_date);
create index if not exists projects_user_status_idx on public.projects(user_id, status);
create index if not exists project_tasks_project_idx on public.project_tasks(project_id, sort_order);
create index if not exists calendar_events_user_start_idx on public.calendar_events(user_id, start_at);
create index if not exists board_posts_board_date_idx on public.board_posts(board_id, post_date desc);

-- Private image bucket. Storage object paths must start with the authenticated user's UUID.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('my-life-private','my-life-private',false,10485760,array['image/jpeg','image/png','image/webp','image/gif'])
on conflict (id) do nothing;

drop policy if exists "Users read own private files" on storage.objects;
create policy "Users read own private files" on storage.objects for select to authenticated
using (bucket_id = 'my-life-private' and (storage.foldername(name))[1] = (select auth.uid())::text);
drop policy if exists "Users upload own private files" on storage.objects;
create policy "Users upload own private files" on storage.objects for insert to authenticated
with check (bucket_id = 'my-life-private' and (storage.foldername(name))[1] = (select auth.uid())::text);
drop policy if exists "Users update own private files" on storage.objects;
create policy "Users update own private files" on storage.objects for update to authenticated
using (bucket_id = 'my-life-private' and (storage.foldername(name))[1] = (select auth.uid())::text)
with check (bucket_id = 'my-life-private' and (storage.foldername(name))[1] = (select auth.uid())::text);
drop policy if exists "Users delete own private files" on storage.objects;
create policy "Users delete own private files" on storage.objects for delete to authenticated
using (bucket_id = 'my-life-private' and (storage.foldername(name))[1] = (select auth.uid())::text);
