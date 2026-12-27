-- =====================================================================
-- EcoBank · Seeder data demo (akun, profil, transaksi)
-- Jalankan di Supabase SQL Editor SETELAH schema.sql dan fix_grants.sql.
-- PIN akun baru: 123456. Akun yang sudah ada tidak diganti PIN-nya.
--
-- PERINGATAN: khusus data demo. Saldo, notifikasi, dan mutasi poin milik
-- 9 nomor di bawah akan DITIMPA.
-- =====================================================================
begin;

-- 1. AKUN LOGIN (trigger buat_profil otomatis membuat baris profiles)
do $$
declare
  u record;
  v_id uuid;
  v_email text;
begin
  for u in select * from (values
    ('081234567890', 'Budi Santoso'),
    ('081200000002', 'Siti Rahmawati'),
    ('081200000003', 'Dewi Lestari'),
    ('081200000004', 'Ani Wijaya'),
    ('081200000005', 'Hendra Gunawan'),
    ('081311112222', 'Agus Susanto'),
    ('081322223333', 'Rahmat Hidayat'),
    ('081344445555', 'Sri Wahyuni'),
    ('081399990000', 'Rina Kusuma')
  ) as t(hp, nama)
  loop
    v_email := u.hp || '@ecobank.app';
    if exists (select 1 from auth.users where email = v_email) then
      continue;
    end if;
    v_id := gen_random_uuid();

    insert into auth.users (
      instance_id, id, aud, role, email, encrypted_password, email_confirmed_at,
      raw_app_meta_data, raw_user_meta_data, created_at, updated_at,
      confirmation_token, recovery_token, email_change_token_new, email_change)
    values (
      '00000000-0000-0000-0000-000000000000', v_id, 'authenticated', 'authenticated',
      v_email, extensions.crypt('123456', extensions.gen_salt('bf')), now(),
      '{"provider":"email","providers":["email"]}',
      jsonb_build_object('nama', u.nama, 'no_hp', u.hp),
      now(), now(), '', '', '', '');

    insert into auth.identities (
      user_id, provider_id, identity_data, provider,
      last_sign_in_at, created_at, updated_at)
    values (
      v_id, v_id::text,
      jsonb_build_object('sub', v_id::text, 'email', v_email),
      'email', now(), now(), now());
  end loop;
end $$;

-- 2. PROFILES
update public.profiles p set
  nama = v.nama, peran = v.peran, alamat = v.alamat, rw = v.rw,
  lat = v.lat, lng = v.lng, wilayah = v.wilayah,
  rw_layanan = v.layanan::int[], saldo = v.saldo
from (values
  ('081234567890','Budi Santoso',  'nasabah','Jl. Melati No. 12, Karangasem',4,-7.5502,110.7875,'','{}',744),
  ('081200000002','Siti Rahmawati','nasabah','Jl. Kenari No. 7, Jajar',      2,-7.5531,110.7842,'','{}',376),
  ('081200000003','Dewi Lestari',  'nasabah','Griya Asri B-12, Karangasem',  6,-7.5478,110.7903,'','{}',425),
  ('081200000004','Ani Wijaya',    'nasabah','Jl. Cendrawasih No. 21, Jajar',1,-7.5556,110.7861,'','{}',450),
  ('081200000005','Hendra Gunawan','nasabah','Jl. Cendana No. 4, Kerten',    5,-7.5589,110.7914,'','{}',0),
  ('081311112222','Agus Susanto',  'petugas','Kantor Bank Sampah',1,-7.5540,110.7890,'RW 01–06','{1,2,3,4,5,6}',0),
  ('081322223333','Rahmat Hidayat','petugas','Kantor Bank Sampah',1,-7.5540,110.7890,'RW 01–03','{1,2,3}',0),
  ('081344445555','Sri Wahyuni',   'petugas','Kantor Bank Sampah',4,-7.5540,110.7890,'RW 04–06','{4,5,6}',0),
  ('081399990000','Rina Kusuma',   'admin',  'Kantor Bank Sampah',1,-7.5540,110.7890,'','{}',0)
) as v(hp, nama, peran, alamat, rw, lat, lng, wilayah, layanan, saldo)
where p.no_hp = v.hp;

-- 3. BERSIHKAN DATA DEMO LAMA (supaya aman dijalankan ulang)
delete from public.setoran   where id like 'EB-DEMO-%';
delete from public.pencairan where id like 'TT-DEMO-%';
delete from public.voucher   where kode like 'KPD-DEMO-%';
delete from public.notifikasi where user_id in (
  select id from public.profiles where no_hp in ('081234567890','081200000002',
  '081200000003','081200000004','081200000005','081311112222','081322223333',
  '081344445555','081399990000'));
delete from public.mutasi_poin where nasabah_id in (
  select id from public.profiles where no_hp in ('081234567890','081200000002',
  '081200000003','081200000004','081200000005'));

-- 4. SETORAN (hari: selisih dari hari ini)
insert into public.setoran (id, nasabah_id, alamat, rw, lat, lng, tanggal, slot,
  status, petugas_id, dibuat, dijemput_pada, selesai_pada, nilai, poin, foto_timbangan)
select v.id, n.id, n.alamat, n.rw, n.lat, n.lng, current_date + v.hari, v.slot,
  v.status, o.id,
  now() + make_interval(days => least(v.hari, 0) - 1),
  case when v.status <> 'diajukan' then now() + make_interval(days => v.hari) end,
  case when v.status = 'selesai' then now() + make_interval(days => v.hari) end,
  v.nilai, v.nilai / 100, v.status = 'selesai'
from (values
  ('EB-DEMO-01','081234567890',-14,'08:00–10:00','selesai', '081311112222',51000),
  ('EB-DEMO-02','081234567890', -7,'10:00–12:00','selesai', '081311112222',18000),
  ('EB-DEMO-03','081234567890', -3,'13:00–15:00','selesai', '081344445555',30400),
  ('EB-DEMO-04','081200000002', -5,'08:00–10:00','selesai', '081322223333',37600),
  ('EB-DEMO-05','081200000003', -2,'10:00–12:00','selesai', '081344445555',42500),
  ('EB-DEMO-06','081200000004',  0,'08:00–10:00','selesai', '081311112222',85000),
  ('EB-DEMO-07','081234567890',  0,'10:00–12:00','dijemput','081311112222',0),
  ('EB-DEMO-08','081234567890',  1,'10:00–12:00','diajukan','081311112222',0),
  ('EB-DEMO-09','081200000002',  1,'08:00–10:00','diajukan',null,0),
  ('EB-DEMO-10','081200000003',  2,'13:00–15:00','diajukan',null,0),
  ('EB-DEMO-11','081200000005',  3,'10:00–12:00','diajukan',null,0)
) as v(id, hp, hari, slot, status, hp_petugas, nilai)
join public.profiles n on n.no_hp = v.hp
left join public.profiles o on o.no_hp = v.hp_petugas;

insert into public.setoran_item
  (setoran_id, urutan, kategori_id, jenis, kemasan, satuan, berat_kg)
values
  ('EB-DEMO-01',0,'logam',  'Kaleng Minuman',         1,'Karung', 6.0),
  ('EB-DEMO-02',0,'kertas', 'Kardus Bekas',           2,'Ikat',   7.2),
  ('EB-DEMO-03',0,'plastik','Botol Air Mineral (PET)',2,'Kardus', 8.0),
  ('EB-DEMO-04',0,'kertas', 'Koran / Majalah',        2,'Ikat',  12.0),
  ('EB-DEMO-04',1,'plastik','Gelas Plastik',          1,'Kardus', 2.0),
  ('EB-DEMO-05',0,'logam',  'Aluminium',              1,'Karung', 5.0),
  ('EB-DEMO-06',0,'logam',  'Besi',                   2,'Karung',10.0),
  ('EB-DEMO-07',0,'plastik','Botol Air Mineral (PET)',2,'Kardus', null),
  ('EB-DEMO-08',0,'plastik','Jeriken / Botol HDPE',   1,'Kardus', null),
  ('EB-DEMO-08',1,'kertas', 'Kardus Bekas',           1,'Ikat',   null),
  ('EB-DEMO-09',0,'kertas', 'HVS / Kertas Kantor',    2,'Ikat',   null),
  ('EB-DEMO-10',0,'logam',  'Kaleng Minuman',         1,'Karung', null),
  ('EB-DEMO-11',0,'kaca',   'Botol Kaca',             1,'Kardus', null),
  ('EB-DEMO-11',1,'dapur',  'Sisa Makanan',           1,'Kantong',null);

-- 5. PENCAIRAN
insert into public.pencairan (id, nasabah_id, poin, metode, status, dibuat, diproses_pada)
select v.id, p.id, v.poin, v.metode, v.status, now() - make_interval(days => v.lalu),
  case when v.status <> 'menunggu' then now() end
from (values
  ('TT-DEMO-01','081200000002',200,'titip_petugas','menunggu',  0),
  ('TT-DEMO-02','081200000003',300,'kantor',       'disetujui', 1),
  ('TT-DEMO-03','081200000004',400,'kantor',       'diserahkan',0)
) as v(id, hp, poin, metode, status, lalu)
join public.profiles p on p.no_hp = v.hp;

-- 6. VOUCHER
insert into public.voucher (nasabah_id, kode, nominal, poin, dibuat, berlaku_sampai)
select id, 'KPD-DEMO-25K1', 25000, 250, now() - interval '1 day', now() + interval '29 days'
from public.profiles where no_hp = '081234567890';

-- 7. MUTASI POIN (jumlahnya sama dengan saldo di profiles)
insert into public.mutasi_poin (nasabah_id, judul, ket, delta, waktu)
select p.id, v.judul, v.ket, v.delta, now() - make_interval(days => v.lalu)
from (values
  ('081234567890','Setoran EB-DEMO-01','6 kg ditimbang',   510,14),
  ('081234567890','Setoran EB-DEMO-02','7,2 kg ditimbang', 180, 7),
  ('081234567890','Setoran EB-DEMO-03','8 kg ditimbang',   304, 3),
  ('081234567890','Tukar voucher Kopdes Rp25.000','KPD-DEMO-25K1',-250,1),
  ('081200000002','Setoran EB-DEMO-04','14 kg ditimbang',  376, 5),
  ('081200000003','Setoran EB-DEMO-05','5 kg ditimbang',   425, 2),
  ('081200000004','Setoran EB-DEMO-06','10 kg ditimbang',  850, 0),
  ('081200000004','Tarik tunai Rp40.000','TT-DEMO-03',    -400, 0)
) as v(hp, judul, ket, delta, lalu)
join public.profiles p on p.no_hp = v.hp;

-- 8. NOTIFIKASI
insert into public.notifikasi (user_id, judul, isi, jenis, tujuan, ref_id)
select p.id, v.judul, v.isi, v.jenis, v.tujuan, v.ref
from (values
  ('081234567890','Petugas menuju lokasimu','Agus Susanto mengambil setoran EB-DEMO-07.','jemput','setoran','EB-DEMO-07'),
  ('081234567890','+304 poin masuk','Setoran EB-DEMO-03 selesai ditimbang.','poin','setoran','EB-DEMO-03'),
  ('081311112222','Tugas baru','Setoran EB-DEMO-08 ditugaskan kepadamu.','tugas','setoran','EB-DEMO-08')
) as v(hp, judul, isi, jenis, tujuan, ref)
join public.profiles p on p.no_hp = v.hp;

commit;

-- Cek hasil
select nama, no_hp, peran, rw, saldo from public.profiles order by peran, nama;