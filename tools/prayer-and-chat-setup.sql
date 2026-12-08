-- My time (Bible Hour): prayer requests and the world chat.
-- It only adds tables whose names start with bh_. It changes nothing else in the project.
-- Safe to run more than once.

-- 1) Prayer requests
create table if not exists public.bh_prayers (
  id bigint generated always as identity primary key,
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  cat text not null default 'other' check (char_length(cat) between 1 and 12),
  text text not null check (char_length(text) between 1 and 400),
  show_name boolean not null default true,
  answered_at timestamptz,
  created_at timestamptz not null default now()
);
create index if not exists bh_prayers_created on public.bh_prayers (created_at desc);

create table if not exists public.bh_prayed (
  prayer_id bigint not null references public.bh_prayers(id) on delete cascade,
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (prayer_id, user_id)
);

alter table public.bh_prayers enable row level security;
alter table public.bh_prayed enable row level security;

drop policy if exists "bh_prayers read own" on public.bh_prayers;
create policy "bh_prayers read own" on public.bh_prayers for select to authenticated using (auth.uid() = user_id);
drop policy if exists "bh_prayers insert own" on public.bh_prayers;
create policy "bh_prayers insert own" on public.bh_prayers for insert to authenticated with check (auth.uid() = user_id);
drop policy if exists "bh_prayers update own" on public.bh_prayers;
create policy "bh_prayers update own" on public.bh_prayers for update to authenticated using (auth.uid() = user_id) with check (auth.uid() = user_id);
drop policy if exists "bh_prayers delete own" on public.bh_prayers;
create policy "bh_prayers delete own" on public.bh_prayers for delete to authenticated using (auth.uid() = user_id);

drop policy if exists "bh_prayed read own" on public.bh_prayed;
create policy "bh_prayed read own" on public.bh_prayed for select to authenticated using (auth.uid() = user_id);
drop policy if exists "bh_prayed insert own" on public.bh_prayed;
create policy "bh_prayed insert own" on public.bh_prayed for insert to authenticated with check (auth.uid() = user_id);
drop policy if exists "bh_prayed delete own" on public.bh_prayed;
create policy "bh_prayed delete own" on public.bh_prayed for delete to authenticated using (auth.uid() = user_id);

-- The wall that signed-in readers see. A request posted without a name never shows who wrote it.
create or replace view public.bh_prayer_wall as
  select p.id, p.cat, p.text, p.show_name, p.answered_at, p.created_at,
         case when p.show_name then p.user_id end as user_id,
         (p.user_id = auth.uid()) as mine,
         (select count(*) from public.bh_prayed d where d.prayer_id = p.id) as prayed,
         exists (select 1 from public.bh_prayed d where d.prayer_id = p.id and d.user_id = auth.uid()) as i_prayed
  from public.bh_prayers p
  where auth.uid() is not null;
revoke all on public.bh_prayer_wall from anon;
grant select on public.bh_prayer_wall to authenticated;

-- 2) World chat (messages, comments and likes)
create table if not exists public.bh_chat (
  id bigint generated always as identity primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  text text not null check (char_length(text) between 1 and 200),
  created_at timestamptz not null default now()
);
create index if not exists bh_chat_created on public.bh_chat (created_at desc);
create table if not exists public.bh_chat_likes (
  msg_id bigint not null references public.bh_chat(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  primary key (msg_id, user_id)
);
alter table public.bh_chat enable row level security;
alter table public.bh_chat_likes enable row level security;
drop policy if exists "bh_chat read" on public.bh_chat;
create policy "bh_chat read" on public.bh_chat for select to authenticated using (true);
drop policy if exists "bh_chat insert own" on public.bh_chat;
create policy "bh_chat insert own" on public.bh_chat for insert to authenticated with check (auth.uid() = user_id);
drop policy if exists "bh_chat delete own" on public.bh_chat;
create policy "bh_chat delete own" on public.bh_chat for delete to authenticated using (auth.uid() = user_id);
drop policy if exists "bh_chat_likes read" on public.bh_chat_likes;
create policy "bh_chat_likes read" on public.bh_chat_likes for select to authenticated using (true);
drop policy if exists "bh_chat_likes insert own" on public.bh_chat_likes;
create policy "bh_chat_likes insert own" on public.bh_chat_likes for insert to authenticated with check (auth.uid() = user_id);
drop policy if exists "bh_chat_likes delete own" on public.bh_chat_likes;
create policy "bh_chat_likes delete own" on public.bh_chat_likes for delete to authenticated using (auth.uid() = user_id);

notify pgrst, 'reload schema';
