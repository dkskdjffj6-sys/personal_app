-- SpotiChat Supabase 스키마 (빠른 프로토타입: 익명 로그인 + authenticated RLS)
-- 사용 전 Supabase 대시보드 > Authentication > Providers > Anonymous Sign-Ins 를 활성화하세요.

create table if not exists public.users (
  spotify_id text primary key,
  display_name text not null,
  avatar_url text,
  top_artists text[] not null default '{}',
  updated_at timestamptz not null default now()
);

create table if not exists public.user_playlists (
  id text primary key,
  owner_spotify_id text not null references public.users(spotify_id) on delete cascade,
  name text not null,
  tracks jsonb not null default '[]'::jsonb,
  updated_at timestamptz not null default now()
);

create table if not exists public.chat_rooms (
  room_id text primary key,
  participant_a text not null,
  participant_b text not null,
  last_message text,
  updated_at timestamptz not null default now()
);

create table if not exists public.messages (
  id bigint generated always as identity primary key,
  room_id text not null references public.chat_rooms(room_id) on delete cascade,
  sender_id text not null,
  text text not null,
  created_at timestamptz not null default now()
);

create index if not exists idx_user_playlists_owner on public.user_playlists(owner_spotify_id);
create index if not exists idx_messages_room_created on public.messages(room_id, created_at);

alter table public.users enable row level security;
alter table public.user_playlists enable row level security;
alter table public.chat_rooms enable row level security;
alter table public.messages enable row level security;

-- 빠른 프로토타입용 정책: 익명 로그인을 포함한 인증 세션(authenticated)에 읽기/쓰기 허용
-- (추후 Edge Function으로 Spotify JWT 검증을 붙일 때 auth.uid() 기반으로 강화)
drop policy if exists "users_authenticated_all" on public.users;
create policy "users_authenticated_all"
  on public.users for all to authenticated
  using (true) with check (true);

drop policy if exists "user_playlists_authenticated_all" on public.user_playlists;
create policy "user_playlists_authenticated_all"
  on public.user_playlists for all to authenticated
  using (true) with check (true);

drop policy if exists "chat_rooms_authenticated_all" on public.chat_rooms;
create policy "chat_rooms_authenticated_all"
  on public.chat_rooms for all to authenticated
  using (true) with check (true);

drop policy if exists "messages_authenticated_all" on public.messages;
create policy "messages_authenticated_all"
  on public.messages for all to authenticated
  using (true) with check (true);

-- 실시간 채팅용 Realtime 활성화
do $$
begin
  if not exists (
    select 1
    from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'messages'
  ) then
    alter publication supabase_realtime add table public.messages;
  end if;
end $$;
