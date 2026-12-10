-- =====================================================================
-- MY LIFE 2027 · Initial core schema  (prefix: days27_)
-- ---------------------------------------------------------------------
-- 하나의 Supabase 프로젝트에서 여러 앱을 함께 쓰기 위해
-- 테이블 · 함수 · 트리거 · 정책 · 인덱스 · 스토리지 버킷 이름에
-- 모두 days27_ (버킷은 days27-) 접두어를 붙였습니다.
--
-- 실행 방법: Supabase 대시보드 → SQL Editor → 이 파일 전체 붙여넣기 → Run
-- 여러 번 실행해도 안전하도록(idempotent) 작성되어 있습니다.
-- =====================================================================

create extension if not exists pgcrypto;

-- ---------------------------------------------------------------------
-- 1. 테이블
-- ---------------------------------------------------------------------

create table if not exists public.days27_profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  email text,
  nickname text not null default '나의 작은 우주',
  avatar_path text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.days27_user_settings (
  user_id uuid primary key references auth.users(id) on delete cascade,
  theme text not null default 'dark-purple',
  start_year integer not null default 2027,
  timezone text not null default 'Asia/Seoul',
  dashboard_layout jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- 현재 웹앱이 실제로 사용하는 동기화 테이블.
-- 사용자 1명당 1행, 앱 전체 기록(다이어리·할 일·가계부·여행·갤러리 등)을 JSON으로 보관합니다.
create table if not exists public.days27_app_state (
  user_id uuid primary key references auth.users(id) on delete cascade,
  data jsonb not null default '{}'::jsonb,
  client_updated_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.days27_diary_entries (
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

create table if not exists public.days27_todos (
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

create table if not exists public.days27_projects (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  title text not null,
  description text,
  progress integer not null default 0 check (progress between 0 and 100),
  status text not null default 'active' check (status in ('active','completed','paused','archived')),
  start_date date,
  end_date date,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.days27_project_tasks (
  id uuid primary key default gen_random_uuid(),
  project_id uuid not null references public.days27_projects(id) on delete cascade,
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

create table if not exists public.days27_calendar_events (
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

create table if not exists public.days27_dday_events (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  title text not null,
  target_date date not null,
  count_type text not null default 'remaining' check (count_type in ('remaining','elapsed')),
  repeat_yearly boolean not null default false,
  created_at timestamptz not null default now()
);

create table if not exists public.days27_custom_boards (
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

create table if not exists public.days27_board_posts (
  id uuid primary key default gen_random_uuid(),
  board_id uuid not null references public.days27_custom_boards(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  title text not null,
  content text not null default '',
  metadata jsonb not null default '{}'::jsonb,
  post_date date not null default current_date,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- ---------------------------------------------------------------------
-- 2. updated_at 자동 갱신
-- ---------------------------------------------------------------------
create or replace function public.days27_set_updated_at()
returns trigger language plpgsql set search_path = '' as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

do $$
declare t text;
begin
  foreach t in array array['days27_profiles','days27_user_settings','days27_app_state','days27_diary_entries','days27_todos','days27_projects','days27_project_tasks','days27_calendar_events','days27_custom_boards','days27_board_posts'] loop
    execute format('drop trigger if exists %I on public.%I', t || '_set_updated_at', t);
    execute format('create trigger %I before update on public.%I for each row execute function public.days27_set_updated_at()', t || '_set_updated_at', t);
  end loop;
end $$;

-- ---------------------------------------------------------------------
-- 3. 회원가입 시 프로필·설정 행 자동 생성
--    auth.users 는 프로젝트 전체가 공유하므로 함수·트리거 이름에도 접두어를 붙여
--    다른 앱의 on_auth_user_created 트리거를 덮어쓰지 않도록 했습니다.
-- ---------------------------------------------------------------------
create or replace function public.days27_handle_new_user()
returns trigger language plpgsql security definer set search_path = '' as $$
begin
  insert into public.days27_profiles (id, email) values (new.id, new.email)
  on conflict (id) do update set email = excluded.email;
  insert into public.days27_user_settings (user_id) values (new.id) on conflict (user_id) do nothing;
  return new;
end;
$$;

drop trigger if exists days27_on_auth_user_created on auth.users;
create trigger days27_on_auth_user_created after insert on auth.users
for each row execute procedure public.days27_handle_new_user();

-- ---------------------------------------------------------------------
-- 4. RLS: 로그인한 본인(auth.uid())의 행만 읽고 쓸 수 있음
-- ---------------------------------------------------------------------
do $$
declare t text;
begin
  foreach t in array array['days27_user_settings','days27_app_state','days27_diary_entries','days27_todos','days27_projects','days27_project_tasks','days27_calendar_events','days27_dday_events','days27_custom_boards','days27_board_posts'] loop
    execute format('alter table public.%I enable row level security', t);
    execute format('drop policy if exists %I on public.%I', t || ' owner access', t);
    execute format('create policy %I on public.%I for all to authenticated using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()))', t || ' owner access', t);
    execute format('grant select, insert, update, delete on public.%I to authenticated', t);
  end loop;
end $$;

-- days27_profiles 는 user_id 대신 id 컬럼을 사용
alter table public.days27_profiles enable row level security;
drop policy if exists "days27_profiles owner access" on public.days27_profiles;
create policy "days27_profiles owner access" on public.days27_profiles
for all to authenticated using (id = (select auth.uid())) with check (id = (select auth.uid()));
grant select, insert, update, delete on public.days27_profiles to authenticated;

-- ---------------------------------------------------------------------
-- 5. 인덱스
-- ---------------------------------------------------------------------
create index if not exists days27_diary_entries_user_date_idx on public.days27_diary_entries(user_id, entry_date desc);
create index if not exists days27_todos_user_due_idx on public.days27_todos(user_id, due_date);
create index if not exists days27_projects_user_status_idx on public.days27_projects(user_id, status);
create index if not exists days27_project_tasks_project_idx on public.days27_project_tasks(project_id, sort_order);
create index if not exists days27_calendar_events_user_start_idx on public.days27_calendar_events(user_id, start_at);
create index if not exists days27_dday_events_user_date_idx on public.days27_dday_events(user_id, target_date);
create index if not exists days27_board_posts_board_date_idx on public.days27_board_posts(board_id, post_date desc);

-- ---------------------------------------------------------------------
-- 6. 비공개 이미지 버킷 (버킷 이름은 하이픈 사용: days27-private)
--    파일 경로는 반드시 "<로그인 사용자 UUID>/파일명" 형태여야 합니다.
--    storage.objects 정책은 프로젝트 전체가 공유하므로 정책 이름에도 접두어를 붙였습니다.
-- ---------------------------------------------------------------------
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('days27-private','days27-private',false,10485760,array['image/jpeg','image/png','image/webp','image/gif'])
on conflict (id) do nothing;

drop policy if exists "days27 read own private files" on storage.objects;
create policy "days27 read own private files" on storage.objects for select to authenticated
using (bucket_id = 'days27-private' and (storage.foldername(name))[1] = (select auth.uid())::text);

drop policy if exists "days27 upload own private files" on storage.objects;
create policy "days27 upload own private files" on storage.objects for insert to authenticated
with check (bucket_id = 'days27-private' and (storage.foldername(name))[1] = (select auth.uid())::text);

drop policy if exists "days27 update own private files" on storage.objects;
create policy "days27 update own private files" on storage.objects for update to authenticated
using (bucket_id = 'days27-private' and (storage.foldername(name))[1] = (select auth.uid())::text)
with check (bucket_id = 'days27-private' and (storage.foldername(name))[1] = (select auth.uid())::text);

drop policy if exists "days27 delete own private files" on storage.objects;
create policy "days27 delete own private files" on storage.objects for delete to authenticated
using (bucket_id = 'days27-private' and (storage.foldername(name))[1] = (select auth.uid())::text);
