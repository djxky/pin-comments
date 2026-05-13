-- pin-comments · 迁移脚本：从 v0.2 (无 project_key) 升到 v0.4 (有 project_key + page_title)
--
-- ⚠️ 这个脚本会删除旧的 comment_pins / comment_messages 表及其所有数据。
--    如果旧评论数据有保留价值，先在 SQL Editor 里 `select * from comment_pins;` 备份。
--
-- 仅当从未跑过 v0.3 / v0.4 时才用这个；
-- 如果你已经在 v0.3，请改用 migrate-add-page-title.sql（保留数据）。

-- ============= 1. 删旧表 =============
drop table if exists public.comment_messages cascade;
drop table if exists public.comment_pins cascade;

-- ============= 2. 按新 schema 重建 =============

create extension if not exists pgcrypto;

create table public.comment_pins (
  id text primary key,
  project_key text not null,
  page_key text not null,
  page_title text,
  selector text not null,
  x_pct double precision not null check (x_pct >= 0 and x_pct <= 1),
  y_pct double precision not null check (y_pct >= 0 and y_pct <= 1),
  is_fixed boolean not null default false,
  status text not null default 'todo' check (status in ('todo', 'fixed', 'confirmed', 'wontfix')),
  created_by text not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.comment_messages (
  id uuid primary key default gen_random_uuid(),
  pin_id text not null references public.comment_pins(id) on delete cascade,
  project_key text not null,
  page_key text not null,
  author text not null,
  body text not null check (char_length(body) <= 500),
  created_at timestamptz not null default now()
);

create index comment_pins_project_page_idx
  on public.comment_pins (project_key, page_key, created_at);
create index comment_pins_project_idx
  on public.comment_pins (project_key);
create index comment_messages_project_page_idx
  on public.comment_messages (project_key, page_key, created_at);
create index comment_messages_pin_id_created_at_idx
  on public.comment_messages (pin_id, created_at);

create or replace function public.set_comment_pin_updated_at()
returns trigger language plpgsql as $$
begin new.updated_at = now(); return new; end;
$$;

create trigger set_comment_pin_updated_at
before update on public.comment_pins
for each row execute function public.set_comment_pin_updated_at();

alter table public.comment_pins enable row level security;
alter table public.comment_messages enable row level security;
alter table public.comment_pins replica identity full;
alter table public.comment_messages replica identity full;

create policy "anon can read comment pins"
on public.comment_pins for select to anon using (true);

create policy "anon can insert comment pins"
on public.comment_pins for insert to anon
with check (
  length(trim(project_key)) between 1 and 80
  and length(trim(page_key)) between 1 and 200
  and (page_title is null or length(page_title) <= 200)
  and length(trim(created_by)) between 1 and 40
  and length(trim(selector)) > 0
);

create policy "anon can update comment pin status"
on public.comment_pins for update to anon
using (true)
with check (status in ('todo', 'fixed', 'confirmed', 'wontfix'));

create policy "anon can delete comment pins"
on public.comment_pins for delete to anon using (true);

create policy "anon can read comment messages"
on public.comment_messages for select to anon using (true);

create policy "anon can insert comment messages"
on public.comment_messages for insert to anon
with check (
  length(trim(project_key)) between 1 and 80
  and length(trim(page_key)) between 1 and 200
  and length(trim(author)) between 1 and 40
  and length(trim(body)) between 1 and 500
);

create policy "anon can delete comment messages"
on public.comment_messages for delete to anon using (true);

-- ============= 3. Realtime 发布 =============

do $$
begin
  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'comment_pins'
  ) then alter publication supabase_realtime add table public.comment_pins; end if;

  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'comment_messages'
  ) then alter publication supabase_realtime add table public.comment_messages; end if;
end;
$$;
