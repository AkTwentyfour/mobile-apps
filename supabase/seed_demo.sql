-- =====================================================================
-- EcoBank · Atur akun demo (jalankan SETELAH 3 akun didaftarkan lewat
-- halaman "Daftar" di aplikasi):
--   081234567890  -> Nasabah (Budi Santoso)
--   081311112222  -> Petugas (Agus Susanto)
--   081399990000  -> Admin   (Rina Kusuma)
-- PIN semua akun: 123456
-- =====================================================================

-- Jadikan petugas & atur wilayah layanannya
update public.profiles
   set peran = 'petugas', wilayah = 'RW 01–06', rw_layanan = '{1,2,3,4,5,6}'
 where no_hp = '081311112222';

-- Jadikan admin
update public.profiles set peran = 'admin' where no_hp = '081399990000';

-- (Opsional) modal poin awal untuk mencoba tukar voucher & tarik tunai
update public.profiles set saldo = 940 where no_hp = '081234567890' and saldo = 0;

-- Cek hasil
select nama, no_hp, peran, rw, saldo from public.profiles order by peran;
