-- Skema database grup sel KTM Connect (Supabase / Postgres).
-- Anggota login anonim (tanpa email/password) lalu gabung dengan kode undangan.
-- Semua data grup hanya bisa dibaca anggota grup itu (Row Level Security).

create extension if not exists pgcrypto;

create table if not exists public.groups (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  invite_code text not null unique,
  created_at timestamptz not null default now()
);

create table if not exists public.members (
  group_id uuid not null references public.groups(id) on delete cascade,
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  display_name text not null check (char_length(display_name) between 1 and 60),
  roles text[] not null default '{}',
  joined_at timestamptz not null default now(),
  primary key (group_id, user_id)
);

create table if not exists public.setlists (
  group_id uuid primary key references public.groups(id) on delete cascade,
  title text not null default '',
  items jsonb not null default '[]'::jsonb,
  updated_by text,
  updated_at timestamptz not null default now()
);

-- Proyek baru tidak otomatis membuka tabel ke API, jadi izin diberikan di sini.
-- Isi tabel tetap dibatasi oleh Row Level Security di bawah.
grant usage on schema public to authenticated;
grant select on public.groups to authenticated;
grant select, update, delete on public.members to authenticated;
grant select, insert, update on public.setlists to authenticated;

alter table public.groups enable row level security;
alter table public.members enable row level security;
alter table public.setlists enable row level security;

create or replace function public.is_member(g uuid)
returns boolean language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.members where group_id = g and user_id = auth.uid());
$$;

create or replace function public.is_wl(g uuid)
returns boolean language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from public.members
    where group_id = g and user_id = auth.uid() and 'wl' = any(roles)
  );
$$;

drop policy if exists "groups: anggota bisa lihat" on public.groups;
create policy "groups: anggota bisa lihat" on public.groups
  for select to authenticated using (public.is_member(id));

drop policy if exists "members: anggota bisa lihat" on public.members;
create policy "members: anggota bisa lihat" on public.members
  for select to authenticated using (public.is_member(group_id));

drop policy if exists "members: anggota bisa atur role" on public.members;
create policy "members: anggota bisa atur role" on public.members
  for update to authenticated using (public.is_member(group_id))
  with check (public.is_member(group_id));

drop policy if exists "members: keluar sendiri" on public.members;
create policy "members: keluar sendiri" on public.members
  for delete to authenticated using (user_id = auth.uid());

drop policy if exists "setlists: anggota bisa lihat" on public.setlists;
create policy "setlists: anggota bisa lihat" on public.setlists
  for select to authenticated using (public.is_member(group_id));

drop policy if exists "setlists: WL bisa tambah" on public.setlists;
create policy "setlists: WL bisa tambah" on public.setlists
  for insert to authenticated with check (public.is_wl(group_id));

drop policy if exists "setlists: WL bisa ubah" on public.setlists;
create policy "setlists: WL bisa ubah" on public.setlists
  for update to authenticated using (public.is_wl(group_id))
  with check (public.is_wl(group_id));

-- Gabung grup dengan kode undangan. Mengembalikan id grup, atau null.
create or replace function public.join_group(code text, name text)
returns uuid language plpgsql security definer set search_path = public as $$
declare gid uuid;
begin
  if auth.uid() is null then
    raise exception 'not signed in';
  end if;
  select id into gid from public.groups where upper(invite_code) = upper(trim(code));
  if gid is null then
    return null;
  end if;
  insert into public.members (group_id, user_id, display_name)
  values (gid, auth.uid(), left(trim(name), 60))
  on conflict (group_id, user_id) do update set display_name = excluded.display_name;
  insert into public.setlists (group_id) values (gid) on conflict do nothing;
  return gid;
end;
$$;

revoke all on function public.join_group(text, text) from public, anon;
grant execute on function public.join_group(text, text) to authenticated;

-- Realtime untuk perubahan anggota dan daftar lagu.
do $$
begin
  begin
    alter publication supabase_realtime add table public.members;
  exception when duplicate_object then null;
  end;
  begin
    alter publication supabase_realtime add table public.setlists;
  exception when duplicate_object then null;
  end;
end $$;

-- Grup pertama: Sel Theresia Lisieux (kode undangan dibuat acak).
insert into public.groups (name, invite_code)
select 'Sel Theresia Lisieux', 'THERESIA-' || upper(substr(encode(gen_random_bytes(4), 'hex'), 1, 6))
where not exists (select 1 from public.groups where name = 'Sel Theresia Lisieux');

select name, invite_code from public.groups;
