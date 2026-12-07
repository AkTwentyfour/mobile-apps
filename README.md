# EcoBank – Aplikasi Bank Sampah

Aplikasi Flutter untuk mendigitalkan Bank Sampah: **Nasabah** mengajukan penjemputan sampah yang sudah dipilah, **Admin** membagi tugas, **Petugas** menjemput dan menimbang, lalu poin masuk ke nasabah. Poin bisa ditukar voucher belanja Kopdes Merah Putih atau dicairkan tunai.

Siklus status transaksi: **Diajukan → Dijemput → Selesai**.

- **Database**: Supabase (PostgreSQL + login + realtime)
- **GPS & peta**: `geolocator` + `flutter_map` (OpenStreetMap, tanpa API key)
- **Tautan**: `url_launcher` (Google Maps & WhatsApp), **QR**: `qr_flutter`

---

## 1. Setup database (sekali saja, ±10 menit)

1. Buka <https://supabase.com> → **Start your project** → login (bisa pakai GitHub) → **New project**.
   Isi nama `ecobank`, buat password database (simpan), region **Southeast Asia (Singapore)** → **Create**.
2. Setelah project siap, buka menu **SQL Editor** → **New query**.
   Salin seluruh isi file `supabase/schema.sql`, tempel, lalu klik **Run**. Harus muncul *Success. No rows returned*.
3. Menu **Authentication → Sign In / Providers → Email**: matikan **Confirm email** → **Save**.
   (Login memakai nomor HP + PIN; aplikasi menyimpannya sebagai `nomorhp@ecobank.app`, jadi tidak ada email konfirmasi.)
4. Menu **Project Settings → API** (atau **Data API**): salin **Project URL** dan **anon public key**.
5. Buka `lib/config.dart`, ganti `https://ISI-PROJECT-ID.supabase.co` dan `ISI_ANON_KEY` dengan dua nilai tadi.

> Anon key memang boleh ada di aplikasi. Data tetap aman karena dilindungi Row Level Security (RLS) di `schema.sql`.

## 2. Jalankan di Chrome (VS Code)

```bash
flutter pub get
flutter run -d chrome
```

Atau di VS Code: pilih device **Chrome** di pojok kanan bawah, lalu tekan `F5`.

Saat diminta, **izinkan akses lokasi** di Chrome (ikon lokasi di address bar). GPS di Chrome berjalan di `localhost`.

Kalau `flutter pub get` gagal karena versi paket, jalankan:

```bash
flutter pub add supabase_flutter geolocator flutter_map latlong2 url_launcher qr_flutter
```

## 3. Buat akun demo

1. Di aplikasi: Login → **Daftar akun nasabah baru**. Buat 3 akun (PIN semua `123456`):
   - `081234567890` – Budi Santoso
   - `081311112222` – Agus Susanto
   - `081399990000` – Rina Kusuma
2. Di Supabase **SQL Editor**, jalankan isi `supabase/seed_demo.sql`. Agus menjadi **petugas**, Rina menjadi **admin**, dan Budi diberi modal 940 poin untuk mencoba voucher/tarik tunai.

## 4. Coba alur lengkap

1. Login **Nasabah** (Budi) → Setor → pilih kategori & jenis → centang "sudah dipilah" → atur pin GPS → **Ajukan** (status *Diajukan*).
2. Login **Admin** (Rina) di tab/browser lain → Bagi Tugas → tugaskan ke Agus (atau *Bagi otomatis*).
3. Login **Petugas** (Agus) → Tugas Saya → lihat peta & jarak → **Mulai Jemput** (*Dijemput*) → centang tiba & terpilah → isi berat → **Selesaikan** (*Selesai*).
4. Di layar Nasabah, status, notifikasi, dan poin berubah otomatis (realtime).
5. Nasabah → Poin → tukar voucher Kopdes / ajukan tarik tunai → Admin → Pencairan → Setujui → Tandai diserahkan.

Tip: buka 2–3 jendela Chrome (satu biasa, satu Incognito) supaya bisa login sebagai peran berbeda bersamaan.

## Struktur folder

```
lib/
  main.dart                  # inisialisasi Supabase, tema, pembatas lebar ponsel
  config.dart                # URL & anon key Supabase
  theme.dart, utils.dart     # warna, format rupiah/kg/tanggal
  data/
    models.dart              # Profil, Kategori, Setoran, Pencairan, Voucher, Notif
    app_state.dart           # baca/tulis Supabase + realtime (ChangeNotifier)
  services/
    lokasi.dart              # GPS (geolocator) + alamat dari koordinat (Nominatim)
  widgets/
    common.dart              # komponen UI, QR, buka Maps/WhatsApp
    peta.dart                # PetaLokasi (tampilkan titik) & PilihLokasi (pilih titik)
  screens/
    splash_page.dart, login_page.dart, daftar_page.dart, belum_setup_page.dart
    nasabah/  petugas/  admin/
  arsip/direktori_minggu10.dart   # tugas minggu 10
supabase/
  schema.sql                 # tabel, RLS, fungsi transaksi, trigger, realtime, kategori
  seed_demo.sql              # atur peran akun demo
```

### Tabel database

| Tabel | Isi |
|-------|-----|
| `profiles` | akun: nama, no HP, peran, alamat, RW, titik GPS rumah, saldo poin |
| `kategori` | kategori sampah & harga per kg (diatur admin) |
| `setoran` | transaksi + status + titik GPS jemput + petugas |
| `setoran_item` | rincian per kategori, berat aktual diisi petugas |
| `pencairan` | tarik tunai (menunggu → disetujui → diserahkan / ditolak) |
| `voucher` | voucher Kopdes hasil tukar poin |
| `notifikasi`, `mutasi_poin` | notifikasi & riwayat poin nasabah |

Semua perubahan data (ajukan, tugaskan, jemput, timbang, tukar, cairkan) lewat **fungsi PostgreSQL** (`supabase.rpc(...)`), sehingga perhitungan poin & saldo terjadi di server dan tidak bisa diakali dari aplikasi.

## Catatan

- Tombol **Simpan ke Galeri** masih mencatat status "tersimpan" saja; untuk menyimpan file gambar sungguhan di HP pakai paket `gal`.
- Peta memakai server tile OpenStreetMap publik (cukup untuk tugas/demo, bukan untuk ribuan pengguna).

## Tes

```bash
flutter test
```
