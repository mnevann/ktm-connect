-- Tahap 2: Pelayan Sel (ketua), Admin, role Pengajar, dan Evaluasi.
-- Jalankan sekali di SQL Editor Supabase setelah schema.sql.

-- Kedudukan anggota: member (anggota), leader (Pelayan Sel), admin.
alter table public.members add column if not exists rank text not null default 'member'
  check (rank in ('member', 'leader', 'admin'));

-- Anggota hanya boleh mengubah nama dan tugas. Kedudukan hanya lewat fungsi di bawah.
revoke update on public.members from authenticated;
grant update (display_name, roles) on public.members to authenticated;

-- Kode rahasia. Tidak bisa dibaca lewat aplikasi (tanpa izin & tanpa policy).
create table if not exists public.group_secrets (
  group_id uuid primary key references public.groups(id) on delete cascade,
  leader_code text not null
);
create table if not exists public.app_secrets (
  id int primary key default 1 check (id = 1),
  admin_code text not null
);
alter table public.group_secrets enable row level security;
alter table public.app_secrets enable row level security;
revoke all on public.group_secrets from anon, authenticated;
revoke all on public.app_secrets from anon, authenticated;

create or replace function public.random_code(prefix text)
returns text language sql volatile set search_path = public, extensions as $$
  select prefix || '-' || upper(substr(encode(gen_random_bytes(6), 'hex'), 1, 8));
$$;

insert into public.group_secrets (group_id, leader_code)
select id, public.random_code('PELAYAN') from public.groups
on conflict do nothing;
insert into public.app_secrets (id, admin_code)
values (1, public.random_code('ADMIN'))
on conflict do nothing;

create or replace function public.my_rank(g uuid)
returns text language sql stable security definer set search_path = public as $$
  select rank from public.members where group_id = g and user_id = auth.uid();
$$;

create or replace function public.is_leader(g uuid)
returns boolean language sql stable security definer set search_path = public as $$
  select coalesce(public.my_rank(g) in ('leader', 'admin'), false);
$$;

create or replace function public.is_admin(g uuid)
returns boolean language sql stable security definer set search_path = public as $$
  select coalesce(public.my_rank(g) = 'admin', false);
$$;

-- Anggota hanya atur diri sendiri; Pelayan Sel / Admin bisa atur semua.
drop policy if exists "members: anggota bisa atur role" on public.members;
drop policy if exists "members: atur diri sendiri atau pelayan" on public.members;
create policy "members: atur diri sendiri atau pelayan" on public.members
  for update to authenticated
  using (user_id = auth.uid() or public.is_leader(group_id))
  with check (user_id = auth.uid() or public.is_leader(group_id));

-- Keluar sendiri, atau dikeluarkan oleh Pelayan Sel (bukan Admin) / Admin.
drop policy if exists "members: keluar sendiri" on public.members;
drop policy if exists "members: keluar atau dikeluarkan" on public.members;
create policy "members: keluar atau dikeluarkan" on public.members
  for delete to authenticated
  using (user_id = auth.uid() or public.is_admin(group_id)
         or (public.is_leader(group_id) and rank <> 'admin'));

-- Daftar lagu: WL, Pelayan Sel, atau Admin.
drop policy if exists "setlists: WL bisa tambah" on public.setlists;
create policy "setlists: WL bisa tambah" on public.setlists
  for insert to authenticated with check (public.is_wl(group_id) or public.is_leader(group_id));
drop policy if exists "setlists: WL bisa ubah" on public.setlists;
create policy "setlists: WL bisa ubah" on public.setlists
  for update to authenticated using (public.is_wl(group_id) or public.is_leader(group_id))
  with check (public.is_wl(group_id) or public.is_leader(group_id));

-- Pakai kode role. Mengembalikan 'admin', 'leader', atau null.
create or replace function public.claim_rank(g uuid, code text)
returns text language plpgsql security definer set search_path = public as $$
declare c text := upper(trim(code));
begin
  if not public.is_member(g) then return null; end if;
  if exists (select 1 from public.app_secrets where upper(admin_code) = c) then
    update public.members set rank = 'admin' where group_id = g and user_id = auth.uid();
    return 'admin';
  end if;
  if exists (select 1 from public.group_secrets where group_id = g and upper(leader_code) = c) then
    update public.members set rank = 'leader'
      where group_id = g and user_id = auth.uid() and rank = 'member';
    return 'leader';
  end if;
  return null;
end;
$$;

-- Admin mengatur kedudukan orang lain; siapa pun boleh turun sendiri jadi anggota.
create or replace function public.set_rank(g uuid, target uuid, new_rank text)
returns void language plpgsql security definer set search_path = public as $$
begin
  if new_rank not in ('member', 'leader') then raise exception 'rank tidak valid'; end if;
  if not (public.is_admin(g) or (target = auth.uid() and new_rank = 'member')) then
    raise exception 'tidak diizinkan';
  end if;
  update public.members set rank = new_rank where group_id = g and user_id = target;
end;
$$;

create or replace function public.get_leader_code(g uuid)
returns text language plpgsql security definer set search_path = public as $$
begin
  if not public.is_admin(g) then return null; end if;
  return (select leader_code from public.group_secrets where group_id = g);
end;
$$;

create or replace function public.new_leader_code(g uuid)
returns text language plpgsql security definer set search_path = public as $$
declare c text := public.random_code('PELAYAN');
begin
  if not public.is_admin(g) then return null; end if;
  insert into public.group_secrets (group_id, leader_code) values (g, c)
  on conflict (group_id) do update set leader_code = excluded.leader_code;
  return c;
end;
$$;

revoke all on function public.claim_rank(uuid, text) from public, anon;
revoke all on function public.set_rank(uuid, uuid, text) from public, anon;
revoke all on function public.get_leader_code(uuid) from public, anon;
revoke all on function public.new_leader_code(uuid) from public, anon;
revoke all on function public.random_code(text) from public, anon, authenticated;
grant execute on function public.claim_rank(uuid, text) to authenticated;
grant execute on function public.set_rank(uuid, uuid, text) to authenticated;
grant execute on function public.get_leader_code(uuid) to authenticated;
grant execute on function public.new_leader_code(uuid) to authenticated;

-- Evaluasi ---------------------------------------------------------------
create table if not exists public.eval_people (
  id uuid primary key default gen_random_uuid(),
  group_id uuid not null references public.groups(id) on delete cascade,
  user_id uuid,
  name text not null,
  created_at timestamptz not null default now()
);
create unique index if not exists eval_people_group_user
  on public.eval_people (group_id, user_id) where user_id is not null;

create table if not exists public.eval_entries (
  id uuid primary key default gen_random_uuid(),
  group_id uuid not null references public.groups(id) on delete cascade,
  person_id uuid not null references public.eval_people(id) on delete cascade,
  task text not null check (task in ('wl', 'musician', 'teacher', 'intercessor')),
  task_date date not null,
  note text not null default '',
  updated_by text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

alter table public.eval_people enable row level security;
alter table public.eval_entries enable row level security;
grant select, delete on public.eval_people to authenticated;
grant select, insert, update, delete on public.eval_entries to authenticated;

drop policy if exists "eval_people: anggota bisa lihat" on public.eval_people;
create policy "eval_people: anggota bisa lihat" on public.eval_people
  for select to authenticated using (public.is_member(group_id));
drop policy if exists "eval_people: pelayan bisa hapus" on public.eval_people;
create policy "eval_people: pelayan bisa hapus" on public.eval_people
  for delete to authenticated using (public.is_leader(group_id));

drop policy if exists "eval_entries: anggota bisa lihat" on public.eval_entries;
create policy "eval_entries: anggota bisa lihat" on public.eval_entries
  for select to authenticated using (public.is_member(group_id));
drop policy if exists "eval_entries: pelayan bisa tambah" on public.eval_entries;
create policy "eval_entries: pelayan bisa tambah" on public.eval_entries
  for insert to authenticated with check (public.is_leader(group_id));
drop policy if exists "eval_entries: pelayan bisa ubah" on public.eval_entries;
create policy "eval_entries: pelayan bisa ubah" on public.eval_entries
  for update to authenticated using (public.is_leader(group_id))
  with check (public.is_leader(group_id));
drop policy if exists "eval_entries: pelayan bisa hapus" on public.eval_entries;
create policy "eval_entries: pelayan bisa hapus" on public.eval_entries
  for delete to authenticated using (public.is_leader(group_id));

-- Nama anggota otomatis masuk evaluasi saat gabung, dan ikut berubah kalau ganti nama.
create or replace function public.join_group(code text, name text)
returns uuid language plpgsql security definer set search_path = public as $$
declare gid uuid; n text := left(trim(name), 60);
begin
  if auth.uid() is null then
    raise exception 'not signed in';
  end if;
  select id into gid from public.groups where upper(invite_code) = upper(trim(code));
  if gid is null then
    return null;
  end if;
  insert into public.members (group_id, user_id, display_name)
  values (gid, auth.uid(), n)
  on conflict (group_id, user_id) do update set display_name = excluded.display_name;
  insert into public.setlists (group_id) values (gid) on conflict do nothing;
  insert into public.eval_people (group_id, user_id, name) values (gid, auth.uid(), n)
  on conflict (group_id, user_id) where user_id is not null do update set name = excluded.name;
  return gid;
end;
$$;

create or replace function public.sync_eval_name()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  update public.eval_people set name = new.display_name
  where group_id = new.group_id and user_id = new.user_id;
  return new;
end;
$$;
drop trigger if exists members_sync_eval_name on public.members;
create trigger members_sync_eval_name after update of display_name on public.members
  for each row execute function public.sync_eval_name();

insert into public.eval_people (group_id, user_id, name)
select group_id, user_id, display_name from public.members
on conflict (group_id, user_id) where user_id is not null do nothing;

do $$
begin
  begin
    alter publication supabase_realtime add table public.eval_people;
  exception when duplicate_object then null;
  end;
  begin
    alter publication supabase_realtime add table public.eval_entries;
  exception when duplicate_object then null;
  end;
end $$;

select (select count(*) from public.group_secrets) as kode_pelayan,
       (select count(*) from public.app_secrets) as kode_admin,
       (select count(*) from public.eval_people) as nama_evaluasi;
