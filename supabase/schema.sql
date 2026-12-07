-- =====================================================================
-- EcoBank · Skema database Supabase (PostgreSQL)
-- Jalankan SEKALI di: Supabase Dashboard > SQL Editor > New query > Run
-- Isi: tabel, keamanan (RLS), fungsi transaksi (RPC), trigger, realtime,
--      dan data awal kategori sampah.
-- =====================================================================

create extension if not exists pgcrypto;

-- ---------------------------------------------------------------------
-- 1. TABEL
-- ---------------------------------------------------------------------

-- Profil pengguna (1 baris per akun Supabase Auth)
create table if not exists public.profiles (
  id          uuid primary key references auth.users(id) on delete cascade,
  nama        text not null,
  no_hp       text not null unique,
  peran       text not null default 'nasabah' check (peran in ('nasabah', 'petugas', 'admin')),
  alamat      text not null default '',
  rw          int  not null default 0,
  lat         double precision,
  lng         double precision,
  wilayah     text not null default '',
  rw_layanan  int[] not null default '{}',     -- khusus petugas: RW yang dilayani
  saldo       int  not null default 0,          -- saldo poin nasabah
  dibuat      timestamptz not null default now()
);

-- Data master kategori sampah (harga diatur admin)
create table if not exists public.kategori (
  id            text primary key,
  nama          text not null,
  nama_pendek   text not null,
  contoh        text not null default '',
  harga_per_kg  int  not null default 0,
  jenis         text[] not null default '{}',
  satuan        text not null default 'Karung',
  residu        boolean not null default false,   -- true: tidak dapat poin
  urutan        int  not null default 0
);

create sequence if not exists public.setoran_seq start 1;

-- Transaksi setoran (siklus: diajukan -> dijemput -> selesai)
create table if not exists public.setoran (
  id              text primary key default ('EB-' || to_char(now(), 'YYYY') || '-' || lpad(nextval('public.setoran_seq')::text, 3, '0')),
  nasabah_id      uuid not null references public.profiles(id) on delete cascade,
  alamat          text not null default '',
  rw              int  not null default 0,
  lat             double precision,
  lng             double precision,
  tanggal         date not null,
  slot            text not null,
  catatan         text not null default '',
  status          text not null default 'diajukan' check (status in ('diajukan', 'dijemput', 'selesai')),
  petugas_id      uuid references public.profiles(id),
  dibuat          timestamptz not null default now(),
  dijemput_pada   timestamptz,
  selesai_pada    timestamptz,
  nilai           int not null default 0,   -- total nilai jual (Rp)
  poin            int not null default 0,
  foto_timbangan  boolean not null default false
);

-- Rincian per kategori dalam satu setoran (berat diisi petugas)
create table if not exists public.setoran_item (
  id           bigint generated always as identity primary key,
  setoran_id   text not null references public.setoran(id) on delete cascade,
  urutan       int  not null default 0,
  kategori_id  text not null references public.kategori(id),
  jenis        text not null,
  kemasan      int  not null default 1,
  satuan       text not null,
  berat_kg     numeric(8, 2)
);

create sequence if not exists public.pencairan_seq start 1;

-- Pencairan poin ke tunai (uang diserahkan manual)
create table if not exists public.pencairan (
  id             text primary key default ('TT-' || to_char(now(), 'YYYY') || '-' || lpad(nextval('public.pencairan_seq')::text, 4, '0')),
  nasabah_id     uuid not null references public.profiles(id) on delete cascade,
  poin           int  not null check (poin >= 200),
  metode         text not null check (metode in ('kantor', 'titip_petugas')),
  status         text not null default 'menunggu' check (status in ('menunggu', 'disetujui', 'diserahkan', 'ditolak')),
  dibuat         timestamptz not null default now(),
  diproses_pada  timestamptz
);

-- Voucher belanja Kopdes hasil tukar poin
create table if not exists public.voucher (
  id              uuid primary key default gen_random_uuid(),
  nasabah_id      uuid not null references public.profiles(id) on delete cascade,
  kode            text not null unique,
  nominal         int  not null,
  poin            int  not null,
  dibuat          timestamptz not null default now(),
  berlaku_sampai  timestamptz not null,
  terpakai        boolean not null default false,
  tersimpan       boolean not null default false
);

create table if not exists public.notifikasi (
  id       bigint generated always as identity primary key,
  user_id  uuid not null references public.profiles(id) on delete cascade,
  judul    text not null,
  isi      text not null,
  jenis    text not null default 'info',   -- kirim | jemput | poin | voucher | pencairan | tolak | tugas
  tujuan   text not null default 'none',   -- none | setoran | voucher | poin
  ref_id   text,
  dibaca   boolean not null default false,
  waktu    timestamptz not null default now()
);

create table if not exists public.mutasi_poin (
  id          bigint generated always as identity primary key,
  nasabah_id  uuid not null references public.profiles(id) on delete cascade,
  judul       text not null,
  ket         text not null default '',
  delta       int  not null,
  waktu       timestamptz not null default now()
);

create index if not exists setoran_nasabah_idx on public.setoran(nasabah_id);
create index if not exists setoran_petugas_idx on public.setoran(petugas_id);
create index if not exists item_setoran_idx on public.setoran_item(setoran_id);
create index if not exists notif_user_idx on public.notifikasi(user_id);

-- ---------------------------------------------------------------------
-- 2. FUNGSI BANTU
-- ---------------------------------------------------------------------

create or replace function public.peran_saya() returns text
language sql stable security definer set search_path = public as $$
  select peran from public.profiles where id = auth.uid();
$$;

create or replace function public.poin_ditahan(p_nasabah uuid) returns int
language sql stable security definer set search_path = public as $$
  select coalesce(sum(poin), 0)::int from public.pencairan
  where nasabah_id = p_nasabah and status in ('menunggu', 'disetujui');
$$;

create or replace function public.tulis_notif(p_user uuid, p_judul text, p_isi text, p_jenis text, p_tujuan text, p_ref text)
returns void language sql security definer set search_path = public as $$
  insert into public.notifikasi (user_id, judul, isi, jenis, tujuan, ref_id)
  values (p_user, p_judul, p_isi, p_jenis, p_tujuan, p_ref);
$$;

create or replace function public.format_rp(n int) returns text
language sql immutable as $$
  select 'Rp' || replace(to_char(n, 'FM999G999G999'), ',', '.');
$$;

-- Profil otomatis dibuat saat akun baru mendaftar (peran selalu nasabah)
create or replace function public.buat_profil() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  insert into public.profiles (id, nama, no_hp, alamat, rw, lat, lng)
  values (
    new.id,
    coalesce(nullif(new.raw_user_meta_data ->> 'nama', ''), 'Nasabah'),
    coalesce(nullif(new.raw_user_meta_data ->> 'no_hp', ''), split_part(new.email, '@', 1)),
    coalesce(new.raw_user_meta_data ->> 'alamat', ''),
    coalesce(nullif(new.raw_user_meta_data ->> 'rw', '')::int, 0),
    nullif(new.raw_user_meta_data ->> 'lat', '')::double precision,
    nullif(new.raw_user_meta_data ->> 'lng', '')::double precision
  );
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.buat_profil();

-- ---------------------------------------------------------------------
-- 3. KEAMANAN (Row Level Security)
--    Baca data lewat SELECT; semua perubahan lewat fungsi RPC di bawah.
-- ---------------------------------------------------------------------

alter table public.profiles     enable row level security;
alter table public.kategori     enable row level security;
alter table public.setoran      enable row level security;
alter table public.setoran_item enable row level security;
alter table public.pencairan    enable row level security;
alter table public.voucher      enable row level security;
alter table public.notifikasi   enable row level security;
alter table public.mutasi_poin  enable row level security;

drop policy if exists "profil terbaca" on public.profiles;
create policy "profil terbaca" on public.profiles
  for select to authenticated using (true);

drop policy if exists "kategori terbaca" on public.kategori;
create policy "kategori terbaca" on public.kategori
  for select to authenticated using (true);

drop policy if exists "setoran terbaca" on public.setoran;
create policy "setoran terbaca" on public.setoran
  for select to authenticated
  using (nasabah_id = auth.uid() or petugas_id = auth.uid() or public.peran_saya() = 'admin');

drop policy if exists "item terbaca" on public.setoran_item;
create policy "item terbaca" on public.setoran_item
  for select to authenticated
  using (exists (
    select 1 from public.setoran s
    where s.id = setoran_id
      and (s.nasabah_id = auth.uid() or s.petugas_id = auth.uid() or public.peran_saya() = 'admin')
  ));

drop policy if exists "pencairan terbaca" on public.pencairan;
create policy "pencairan terbaca" on public.pencairan
  for select to authenticated
  using (nasabah_id = auth.uid() or public.peran_saya() = 'admin');

drop policy if exists "voucher terbaca" on public.voucher;
create policy "voucher terbaca" on public.voucher
  for select to authenticated
  using (nasabah_id = auth.uid() or public.peran_saya() = 'admin');

drop policy if exists "notif terbaca" on public.notifikasi;
create policy "notif terbaca" on public.notifikasi
  for select to authenticated using (user_id = auth.uid());

drop policy if exists "notif ditandai dibaca" on public.notifikasi;
create policy "notif ditandai dibaca" on public.notifikasi
  for update to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());

drop policy if exists "mutasi terbaca" on public.mutasi_poin;
create policy "mutasi terbaca" on public.mutasi_poin
  for select to authenticated using (nasabah_id = auth.uid() or public.peran_saya() = 'admin');

-- ---------------------------------------------------------------------
-- 4. FUNGSI TRANSAKSI (dipanggil aplikasi lewat supabase.rpc)
-- ---------------------------------------------------------------------

-- NASABAH: ubah alamat & titik GPS
create or replace function public.ubah_lokasi(p_alamat text, p_rw int, p_lat double precision, p_lng double precision)
returns void language plpgsql security definer set search_path = public as $$
begin
  update public.profiles
     set alamat = coalesce(p_alamat, alamat), rw = coalesce(p_rw, rw), lat = p_lat, lng = p_lng
   where id = auth.uid();
end;
$$;

-- NASABAH: ajukan setoran. p_items = [{kategori_id, jenis, kemasan, satuan}, ...]
create or replace function public.ajukan_setoran(
  p_items jsonb, p_tanggal date, p_slot text, p_catatan text,
  p_alamat text, p_lat double precision, p_lng double precision
) returns text language plpgsql security definer set search_path = public as $$
declare
  v_saya public.profiles;
  v_id   text;
  v_it   jsonb;
  v_i    int := 0;
begin
  select * into v_saya from public.profiles where id = auth.uid();
  if not found or v_saya.peran <> 'nasabah' then
    raise exception 'Hanya nasabah yang bisa mengajukan setoran';
  end if;
  if p_items is null or jsonb_array_length(p_items) = 0 then
    raise exception 'Pilih minimal satu kategori sampah';
  end if;
  if p_tanggal < current_date then
    raise exception 'Tanggal penjemputan tidak boleh lewat';
  end if;

  insert into public.setoran (nasabah_id, alamat, rw, lat, lng, tanggal, slot, catatan)
  values (v_saya.id, coalesce(nullif(p_alamat, ''), v_saya.alamat), v_saya.rw,
          coalesce(p_lat, v_saya.lat), coalesce(p_lng, v_saya.lng),
          p_tanggal, p_slot, coalesce(p_catatan, ''))
  returning id into v_id;

  for v_it in select value from jsonb_array_elements(p_items) loop
    insert into public.setoran_item (setoran_id, urutan, kategori_id, jenis, kemasan, satuan)
    values (v_id, v_i, v_it ->> 'kategori_id', v_it ->> 'jenis',
            greatest(coalesce((v_it ->> 'kemasan')::int, 1), 1), v_it ->> 'satuan');
    v_i := v_i + 1;
  end loop;

  perform public.tulis_notif(v_saya.id, 'Pengajuan setor terkirim',
    v_id || ' dijadwalkan ' || to_char(p_tanggal, 'DD/MM/YYYY') || ' · ' || p_slot || '. Menunggu petugas ditugaskan.',
    'kirim', 'setoran', v_id);
  return v_id;
end;
$$;

-- ADMIN: tugaskan setoran ke petugas
create or replace function public.tugaskan(p_setoran text, p_petugas uuid)
returns void language plpgsql security definer set search_path = public as $$
declare v_nama text;
begin
  if public.peran_saya() <> 'admin' then raise exception 'Hanya admin yang bisa membagi tugas'; end if;
  select nama into v_nama from public.profiles where id = p_petugas and peran = 'petugas';
  if not found then raise exception 'Petugas tidak ditemukan'; end if;
  update public.setoran set petugas_id = p_petugas where id = p_setoran and status = 'diajukan';
  if not found then raise exception 'Setoran tidak bisa ditugaskan (sudah dijemput/selesai)'; end if;
  perform public.tulis_notif(p_petugas, 'Tugas baru', 'Setoran ' || p_setoran || ' ditugaskan kepadamu.', 'tugas', 'setoran', p_setoran);
end;
$$;

-- ADMIN: bagi otomatis semua setoran yang belum ditugaskan
create or replace function public.bagi_otomatis() returns int
language plpgsql security definer set search_path = public as $$
declare
  v_s record;
  v_p uuid;
  v_n int := 0;
begin
  if public.peran_saya() <> 'admin' then raise exception 'Hanya admin yang bisa membagi tugas'; end if;
  for v_s in select id, rw from public.setoran where status = 'diajukan' and petugas_id is null order by tanggal loop
    select p.id into v_p
      from public.profiles p
     where p.peran = 'petugas'
     order by (v_s.rw = any(p.rw_layanan)) desc,
              (select count(*) from public.setoran x where x.petugas_id = p.id and x.status <> 'selesai'),
              cardinality(p.rw_layanan)
     limit 1;
    if not found then exit; end if;
    update public.setoran set petugas_id = v_p where id = v_s.id;
    perform public.tulis_notif(v_p, 'Tugas baru', 'Setoran ' || v_s.id || ' ditugaskan kepadamu.', 'tugas', 'setoran', v_s.id);
    v_n := v_n + 1;
  end loop;
  return v_n;
end;
$$;

-- PETUGAS: mulai jemput (diajukan -> dijemput)
create or replace function public.mulai_jemput(p_id text)
returns void language plpgsql security definer set search_path = public as $$
declare v_s public.setoran; v_nama text;
begin
  select * into v_s from public.setoran where id = p_id;
  if not found or v_s.petugas_id is distinct from auth.uid() then raise exception 'Tugas ini bukan milikmu'; end if;
  if v_s.status <> 'diajukan' then raise exception 'Setoran sudah %', v_s.status; end if;
  update public.setoran set status = 'dijemput', dijemput_pada = now() where id = p_id;
  select nama into v_nama from public.profiles where id = auth.uid();
  perform public.tulis_notif(v_s.nasabah_id, 'Petugas menuju lokasimu',
    v_nama || ' mengambil setoran ' || p_id || '. Siapkan sampah di titik jemput.', 'jemput', 'setoran', p_id);
end;
$$;

-- PETUGAS: selesaikan (dijemput -> selesai). p_berat = [5.4, 3.0, ...] sesuai urutan item
create or replace function public.selesaikan_setoran(p_id text, p_berat jsonb, p_foto boolean)
returns int language plpgsql security definer set search_path = public as $$
declare
  v_s     public.setoran;
  v_r     record;
  v_idx   int := 0;
  v_nilai int;
  v_berat numeric;
  v_poin  int;
begin
  select * into v_s from public.setoran where id = p_id;
  if not found or v_s.petugas_id is distinct from auth.uid() then raise exception 'Tugas ini bukan milikmu'; end if;
  if v_s.status <> 'dijemput' then raise exception 'Tekan Mulai Jemput dulu'; end if;

  for v_r in select id from public.setoran_item where setoran_id = p_id order by urutan, id loop
    update public.setoran_item
       set berat_kg = greatest(coalesce((p_berat ->> v_idx)::numeric, 0), 0)
     where id = v_r.id;
    v_idx := v_idx + 1;
  end loop;

  select coalesce(sum(round(i.berat_kg * k.harga_per_kg)), 0)::int, coalesce(sum(i.berat_kg), 0)
    into v_nilai, v_berat
    from public.setoran_item i join public.kategori k on k.id = i.kategori_id
   where i.setoran_id = p_id;
  if v_berat <= 0 then raise exception 'Isi berat aktual dulu'; end if;
  v_poin := v_nilai / 100;

  update public.setoran
     set status = 'selesai', selesai_pada = now(), nilai = v_nilai, poin = v_poin, foto_timbangan = coalesce(p_foto, false)
   where id = p_id;
  update public.profiles set saldo = saldo + v_poin where id = v_s.nasabah_id;
  insert into public.mutasi_poin (nasabah_id, judul, ket, delta)
  values (v_s.nasabah_id, 'Setoran ' || p_id, replace(v_berat::text, '.', ',') || ' kg ditimbang', v_poin);
  perform public.tulis_notif(v_s.nasabah_id, '+' || v_poin || ' poin masuk',
    'Setoran ' || p_id || ' selesai ditimbang (' || replace(v_berat::text, '.', ',') || ' kg). Saldo poinmu bertambah.',
    'poin', 'setoran', p_id);
  return v_poin;
end;
$$;

-- NASABAH: tukar poin jadi voucher Kopdes (1 poin = Rp100)
create or replace function public.tukar_voucher(p_nominal int)
returns uuid language plpgsql security definer set search_path = public as $$
declare
  v_saya public.profiles;
  v_poin int := p_nominal / 100;
  v_kode text;
  v_id   uuid;
begin
  select * into v_saya from public.profiles where id = auth.uid() for update;
  if not found or v_saya.peran <> 'nasabah' then raise exception 'Hanya nasabah yang bisa menukar poin'; end if;
  if p_nominal not in (10000, 25000, 50000) then raise exception 'Nominal voucher tidak tersedia'; end if;
  if v_saya.saldo - public.poin_ditahan(v_saya.id) < v_poin then raise exception 'Poin tidak cukup'; end if;

  loop
    v_kode := 'KPD-' || upper(substr(md5(random()::text), 1, 4)) || '-' || upper(substr(md5(random()::text), 1, 4));
    exit when not exists (select 1 from public.voucher where kode = v_kode);
  end loop;

  update public.profiles set saldo = saldo - v_poin where id = v_saya.id;
  insert into public.voucher (nasabah_id, kode, nominal, poin, berlaku_sampai)
  values (v_saya.id, v_kode, p_nominal, v_poin, now() + interval '30 days')
  returning id into v_id;
  insert into public.mutasi_poin (nasabah_id, judul, ket, delta)
  values (v_saya.id, 'Tukar voucher Kopdes ' || public.format_rp(p_nominal), v_kode, -v_poin);
  perform public.tulis_notif(v_saya.id, 'Voucher Kopdes siap dipakai',
    'Voucher belanja ' || public.format_rp(p_nominal) || ' berlaku 30 hari. Tunjukkan kodenya ke kasir Kopdes.',
    'voucher', 'voucher', v_id::text);
  return v_id;
end;
$$;

create or replace function public.tandai_voucher_tersimpan(p_id uuid)
returns void language sql security definer set search_path = public as $$
  update public.voucher set tersimpan = true where id = p_id and nasabah_id = auth.uid();
$$;

-- NASABAH: ajukan pencairan tunai (poin ditahan)
create or replace function public.ajukan_pencairan(p_poin int, p_metode text)
returns text language plpgsql security definer set search_path = public as $$
declare v_saya public.profiles; v_id text;
begin
  select * into v_saya from public.profiles where id = auth.uid() for update;
  if not found or v_saya.peran <> 'nasabah' then raise exception 'Hanya nasabah yang bisa mencairkan poin'; end if;
  if p_poin < 200 then raise exception 'Minimal pencairan 200 poin'; end if;
  if v_saya.saldo - public.poin_ditahan(v_saya.id) < p_poin then raise exception 'Poin tidak cukup'; end if;
  insert into public.pencairan (nasabah_id, poin, metode) values (v_saya.id, p_poin, p_metode) returning id into v_id;
  perform public.tulis_notif(v_saya.id, 'Pencairan diajukan',
    public.format_rp(p_poin * 100) || ' (' || p_poin || ' poin) menunggu persetujuan admin. Poin ditahan sementara.',
    'pencairan', 'poin', v_id);
  return v_id;
end;
$$;

-- ADMIN: setujui / tolak / serahkan pencairan
create or replace function public.setujui_pencairan(p_id text)
returns void language plpgsql security definer set search_path = public as $$
declare v_p public.pencairan; v_saldo int;
begin
  if public.peran_saya() <> 'admin' then raise exception 'Hanya admin'; end if;
  select * into v_p from public.pencairan where id = p_id for update;
  if not found or v_p.status <> 'menunggu' then raise exception 'Pengajuan tidak bisa disetujui'; end if;
  select saldo into v_saldo from public.profiles where id = v_p.nasabah_id;
  if v_saldo - (public.poin_ditahan(v_p.nasabah_id) - v_p.poin) < v_p.poin then
    raise exception 'Saldo poin nasabah tidak cukup';
  end if;
  update public.pencairan set status = 'disetujui', diproses_pada = now() where id = p_id;
  perform public.tulis_notif(v_p.nasabah_id, 'Pencairan disetujui',
    public.format_rp(v_p.poin * 100) || ' siap diserahkan. Tunjukkan kode ' || p_id || '.', 'pencairan', 'poin', p_id);
end;
$$;

create or replace function public.tolak_pencairan(p_id text)
returns void language plpgsql security definer set search_path = public as $$
declare v_p public.pencairan;
begin
  if public.peran_saya() <> 'admin' then raise exception 'Hanya admin'; end if;
  select * into v_p from public.pencairan where id = p_id for update;
  if not found or v_p.status not in ('menunggu', 'disetujui') then raise exception 'Pengajuan tidak bisa ditolak'; end if;
  update public.pencairan set status = 'ditolak', diproses_pada = now() where id = p_id;
  perform public.tulis_notif(v_p.nasabah_id, 'Pencairan ditolak',
    v_p.poin || ' poin dikembalikan ke saldomu.', 'tolak', 'poin', p_id);
end;
$$;

create or replace function public.serahkan_pencairan(p_id text)
returns void language plpgsql security definer set search_path = public as $$
declare v_p public.pencairan;
begin
  if public.peran_saya() <> 'admin' then raise exception 'Hanya admin'; end if;
  select * into v_p from public.pencairan where id = p_id for update;
  if not found or v_p.status <> 'disetujui' then raise exception 'Setujui pengajuan dulu'; end if;
  update public.pencairan set status = 'diserahkan', diproses_pada = now() where id = p_id;
  update public.profiles set saldo = saldo - v_p.poin where id = v_p.nasabah_id;
  insert into public.mutasi_poin (nasabah_id, judul, ket, delta)
  values (v_p.nasabah_id, 'Tarik tunai ' || public.format_rp(v_p.poin * 100), p_id, -v_p.poin);
  perform public.tulis_notif(v_p.nasabah_id, 'Uang tunai sudah diserahkan',
    public.format_rp(v_p.poin * 100) || ' diterima. ' || v_p.poin || ' poin terpotong dari saldo.', 'poin', 'poin', p_id);
end;
$$;

-- ADMIN: simpan harga. p_harga = {"plastik": 3800, "kertas": 2500, ...}
create or replace function public.simpan_harga(p_harga jsonb)
returns void language plpgsql security definer set search_path = public as $$
declare v_k text; v_v jsonb;
begin
  if public.peran_saya() <> 'admin' then raise exception 'Hanya admin'; end if;
  for v_k, v_v in select key, value from jsonb_each(p_harga) loop
    update public.kategori set harga_per_kg = greatest((v_v #>> '{}')::int, 0)
     where id = v_k and residu = false;
  end loop;
end;
$$;

-- Fungsi hanya untuk pengguna yang sudah login (bukan anon)
revoke execute on function public.ubah_lokasi(text, int, double precision, double precision) from public, anon;
revoke execute on function public.ajukan_setoran(jsonb, date, text, text, text, double precision, double precision) from public, anon;
revoke execute on function public.tugaskan(text, uuid) from public, anon;
revoke execute on function public.bagi_otomatis() from public, anon;
revoke execute on function public.mulai_jemput(text) from public, anon;
revoke execute on function public.selesaikan_setoran(text, jsonb, boolean) from public, anon;
revoke execute on function public.tukar_voucher(int) from public, anon;
revoke execute on function public.tandai_voucher_tersimpan(uuid) from public, anon;
revoke execute on function public.ajukan_pencairan(int, text) from public, anon;
revoke execute on function public.setujui_pencairan(text) from public, anon;
revoke execute on function public.tolak_pencairan(text) from public, anon;
revoke execute on function public.serahkan_pencairan(text) from public, anon;
revoke execute on function public.simpan_harga(jsonb) from public, anon;
grant execute on function public.ubah_lokasi(text, int, double precision, double precision) to authenticated;
grant execute on function public.ajukan_setoran(jsonb, date, text, text, text, double precision, double precision) to authenticated;
grant execute on function public.tugaskan(text, uuid) to authenticated;
grant execute on function public.bagi_otomatis() to authenticated;
grant execute on function public.mulai_jemput(text) to authenticated;
grant execute on function public.selesaikan_setoran(text, jsonb, boolean) to authenticated;
grant execute on function public.tukar_voucher(int) to authenticated;
grant execute on function public.tandai_voucher_tersimpan(uuid) to authenticated;
grant execute on function public.ajukan_pencairan(int, text) to authenticated;
grant execute on function public.setujui_pencairan(text) to authenticated;
grant execute on function public.tolak_pencairan(text) to authenticated;
grant execute on function public.serahkan_pencairan(text) to authenticated;
grant execute on function public.simpan_harga(jsonb) to authenticated;
revoke execute on function public.tulis_notif(uuid, text, text, text, text, text) from public, anon, authenticated;

-- ---------------------------------------------------------------------
-- 5. REALTIME (status ikut berubah di HP lain tanpa refresh)
-- ---------------------------------------------------------------------
do $$
declare t text;
begin
  foreach t in array array['setoran', 'setoran_item', 'pencairan', 'voucher', 'notifikasi', 'kategori', 'profiles', 'mutasi_poin'] loop
    begin
      execute format('alter publication supabase_realtime add table public.%I', t);
    exception when duplicate_object then null;
    end;
  end loop;
end $$;

-- ---------------------------------------------------------------------
-- 6. DATA AWAL KATEGORI
-- ---------------------------------------------------------------------
insert into public.kategori (id, nama, nama_pendek, contoh, harga_per_kg, jenis, satuan, residu, urutan) values
  ('plastik', 'Plastik',               'Plastik', 'Botol PET, gelas, jeriken HDPE',      3800, array['Botol Air Mineral (PET)', 'Gelas Plastik', 'Jeriken / Botol HDPE', 'Kantong Kresek'], 'Kardus',  false, 1),
  ('kertas',  'Kertas & Kardus',       'Kertas',  'Kardus, koran, HVS bekas',            2500, array['Kardus Bekas', 'Koran / Majalah', 'HVS / Kertas Kantor', 'Duplex'],              'Ikat',    false, 2),
  ('logam',   'Logam & Kaleng',        'Logam',   'Kaleng minuman, besi, aluminium',     8500, array['Kaleng Minuman', 'Besi', 'Aluminium', 'Tembaga'],                                'Karung',  false, 3),
  ('kaca',    'Kaca',                  'Kaca',    'Botol kaca, toples',                  1200, array['Botol Kaca', 'Toples Kaca'],                                                     'Kardus',  false, 4),
  ('dapur',   'Sampah Dapur & Residu', 'Dapur',   'Sisa makanan, tisu, popok, styrofoam',   0, array['Sisa Makanan', 'Tisu / Popok', 'Styrofoam', 'Residu Campuran'],                  'Kantong', true,  5)
on conflict (id) do nothing;
