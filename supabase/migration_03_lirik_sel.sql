-- Lirik khusus Sel: lagu tambahan di luar Jilid I/II dan lirik yang diedit.
-- Hanya anggota grup yang bisa melihat; WL dan Pelayan Sel/Admin yang menulis.
create table if not exists public.group_lyrics (
  group_id uuid not null references public.groups(id) on delete cascade,
  song_id text not null check (char_length(song_id) between 1 and 80),
  version_index int not null default 0,
  extra boolean not null default false,
  song_key text not null default '' check (char_length(song_key) <= 20),
  doc jsonb not null check (octet_length(doc::text) < 200000),
  updated_by text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  primary key (group_id, song_id, version_index)
);
alter table public.group_lyrics enable row level security;
revoke all on public.group_lyrics from anon;
grant select, insert, update, delete on public.group_lyrics to authenticated;
drop policy if exists "group_lyrics: anggota bisa lihat" on public.group_lyrics;
create policy "group_lyrics: anggota bisa lihat" on public.group_lyrics
  for select to authenticated using (public.is_member(group_id));
drop policy if exists "group_lyrics: WL bisa tambah" on public.group_lyrics;
create policy "group_lyrics: WL bisa tambah" on public.group_lyrics
  for insert to authenticated
  with check (public.is_wl(group_id) or public.is_leader(group_id));
drop policy if exists "group_lyrics: WL bisa ubah" on public.group_lyrics;
create policy "group_lyrics: WL bisa ubah" on public.group_lyrics
  for update to authenticated
  using (public.is_wl(group_id) or public.is_leader(group_id))
  with check (public.is_wl(group_id) or public.is_leader(group_id));
drop policy if exists "group_lyrics: WL bisa hapus" on public.group_lyrics;
create policy "group_lyrics: WL bisa hapus" on public.group_lyrics
  for delete to authenticated
  using (public.is_wl(group_id) or public.is_leader(group_id));
do $$
begin
  alter publication supabase_realtime add table public.group_lyrics;
exception when duplicate_object then null;
end $$;
