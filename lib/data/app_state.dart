import 'dart:async';

import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config.dart';
import '../services/lokasi.dart';
import '../theme.dart';
import 'models.dart';

/// Pesan error yang ramah untuk ditampilkan ke pengguna.
String pesanGalat(Object e) {
  if (e is AuthException) {
    final m = e.message.toLowerCase();
    if (m.contains('invalid login')) return 'Nomor HP atau PIN salah';
    if (m.contains('already registered') ||
        m.contains('already been registered')) {
      return 'Nomor HP sudah terdaftar. Silakan masuk.';
    }
    if (m.contains('email not confirmed')) {
      return 'Akun belum dikonfirmasi. Matikan "Confirm email" di Supabase (lihat README).';
    }
    if (m.contains('rate limit')) {
      return 'Supabase masih mengirim email konfirmasi. Matikan "Confirm email" di Authentication → Sign In / Providers → Email.';
    }
    if (m.contains('password')) return 'PIN harus 6 digit';
    return e.message;
  }
  if (e is PostgrestException) return e.message;
  if (e is LokasiGagal) return e.pesan;
  final s = e.toString();
  if (s.contains('Failed host lookup') ||
      s.contains('ClientException') ||
      s.contains('SocketException')) {
    return 'Tidak ada koneksi ke server. Cek internet / konfigurasi Supabase.';
  }
  return s.replaceFirst('Exception: ', '');
}

String _tglSql(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

DateTime? _waktu(dynamic v) =>
    v == null ? null : DateTime.parse(v as String).toLocal();
double? _dbl(dynamic v) => v == null ? null : (v as num).toDouble();
int _int(dynamic v) => v == null ? 0 : (v as num).toInt();

/// Satu sumber data untuk seluruh aplikasi, tersambung ke Supabase.
class AppState extends ChangeNotifier {
  SupabaseClient get _db => Supabase.instance.client;

  // ---------------- Sesi ----------------
  Profil? saya;
  bool memuat = false;
  LatLng? posisiSaya; // posisi GPS terakhir perangkat

  // ---------------- Data (cache dari database) ----------------
  final List<Kategori> kategori = [];
  final List<Petugas> petugas = [];
  final List<Setoran> setoran = [];
  final List<Pencairan> pencairan = [];
  final List<Voucher> voucher = [];
  final List<Notif> notif = [];
  final List<Mutasi> mutasi = [];
  final Map<String, int> saldo = {}; // id profil -> saldo poin
  final Map<String, String> _nama = {};
  final Map<String, String> _hp = {};

  RealtimeChannel? _kanal;
  Timer? _jeda;

  // ---------------- Getter bantu ----------------
  Peran? get peran => saya?.peran;

  bool get sudahLogin => saya != null;

  /// Ambil daftar kategori & harga untuk mode tamu (sebelum login).
  Future<void> muatKategoriPublik() async {
    final rows = await _db.from('kategori').select().order('urutan');
    kategori
      ..clear()
      ..addAll(
        (rows as List).map((r) => _kategoriDari(Map<String, dynamic>.from(r))),
      );
    notifyListeners();
  }

  String get idSaya => saya?.id ?? '';
  String get namaNasabah => saya?.nama ?? '';
  String get teleponNasabah => saya?.noHp ?? '';
  String get alamatNasabah =>
      (saya?.alamat ?? '').isEmpty ? 'Alamat belum diisi' : saya!.alamat;
  int get rwNasabah => saya?.rw ?? 0;
  String get namaAdmin => saya?.nama ?? '';
  LatLng? get titikRumah => (saya?.lat != null && saya?.lng != null)
      ? LatLng(saya!.lat!, saya!.lng!)
      : null;

  Petugas get petugasLogin => Petugas(
    id: idSaya,
    nama: saya?.nama ?? '',
    inisial: inisialDari(saya?.nama ?? ''),
    wilayah: (saya?.wilayah ?? '').isEmpty ? 'Semua RW' : saya!.wilayah,
    rw: saya?.rwLayanan ?? const [],
    noHp: saya?.noHp ?? '',
  );

  Kategori kat(String id) {
    for (final k in kategori) {
      if (k.id == id) return k;
    }
    return _kategoriDari({'id': id, 'nama': id, 'nama_pendek': id});
  }

  List<Kategori> get kategoriBernilai =>
      kategori.where((k) => !k.residu).toList();

  Petugas? petugasById(String? id) {
    if (id == null) return null;
    for (final p in petugas) {
      if (p.id == id) return p;
    }
    return null;
  }

  Setoran setoranById(String id) => setoran.firstWhere((s) => s.id == id);
  Setoran? cariSetoran(String id) {
    for (final s in setoran) {
      if (s.id == id) return s;
    }
    return null;
  }

  Voucher? voucherById(String id) {
    for (final v in voucher) {
      if (v.id == id) return v;
    }
    return null;
  }

  Pencairan pencairanById(String id) => pencairan.firstWhere((p) => p.id == id);

  int saldoOf(String nasabahId) => saldo[nasabahId] ?? 0;
  int ditahanOf(String nasabahId) => pencairan
      .where((p) => p.nasabahId == nasabahId && p.aktif)
      .fold(0, (a, p) => a + p.poin);

  int get saldoSaya => saya?.saldo ?? 0;
  int get ditahanSaya => ditahanOf(idSaya);
  int get poinTersedia => saldoSaya - ditahanSaya;

  List<Setoran> get setoranSaya =>
      setoran.where((s) => s.nasabahId == idSaya).toList();

  Setoran? get setoranAktifSaya {
    final aktif = setoranSaya
        .where((s) => s.status != StatusSetoran.selesai)
        .toList();
    if (aktif.isEmpty) return null;
    final dijemput = aktif.where((s) => s.status == StatusSetoran.dijemput);
    return dijemput.isNotEmpty ? dijemput.first : aktif.first;
  }

  List<Voucher> get voucherSaya =>
      voucher.where((v) => v.nasabahId == idSaya).toList().reversed.toList();

  Pencairan? get pencairanAktifSaya {
    for (final p in pencairan.reversed) {
      if (p.nasabahId == idSaya && p.aktif) return p;
    }
    return null;
  }

  int get notifBelumDibaca => notif.where((n) => !n.dibaca).length;

  List<Setoran> tugasPetugas(String petugasId, StatusSetoran status) {
    final list = setoran
        .where((s) => s.petugasId == petugasId && s.status == status)
        .toList();
    list.sort((a, b) => a.tanggal.compareTo(b.tanggal));
    return list;
  }

  List<Setoran> get belumDitugaskan => setoran
      .where((s) => s.status == StatusSetoran.diajukan && s.petugasId == null)
      .toList();

  List<Setoran> get sudahDitugaskan => setoran
      .where((s) => s.status != StatusSetoran.selesai && s.petugasId != null)
      .toList();

  int bebanPetugas(String petugasId) => setoran
      .where(
        (s) => s.petugasId == petugasId && s.status != StatusSetoran.selesai,
      )
      .length;

  bool saldoCukup(Pencairan p) =>
      saldoOf(p.nasabahId) -
          (ditahanOf(p.nasabahId) - (p.aktif ? p.poin : 0)) >=
      p.poin;

  bool _hariIni(DateTime? d) {
    if (d == null) return false;
    final n = DateTime.now();
    return d.year == n.year && d.month == n.month && d.day == n.day;
  }

  int get selesaiHariIni => setoran
      .where(
        (s) => s.status == StatusSetoran.selesai && _hariIni(s.selesaiPada),
      )
      .length;

  /// Petugas yang paling cocok: melayani RW tsb & bebannya paling sedikit.
  Petugas? saranPetugas(Setoran s) {
    if (petugas.isEmpty) return null;
    final daftar = List<Petugas>.of(petugas);
    daftar.sort((a, b) {
      final cocokA = a.rw.contains(s.rw) ? 0 : 1;
      final cocokB = b.rw.contains(s.rw) ? 0 : 1;
      if (cocokA != cocokB) return cocokA.compareTo(cocokB);
      final beban = bebanPetugas(a.id).compareTo(bebanPetugas(b.id));
      if (beban != 0) return beban;
      return a.rw.length.compareTo(b.rw.length);
    });
    return daftar.first;
  }

  /// Jarak dari posisi GPS perangkat ke titik jemput setoran.
  String jarakKe(Setoran s) {
    if (posisiSaya == null || !s.punyaTitik) return '—';
    return Lokasi.teksJarak(Lokasi.meter(posisiSaya!, LatLng(s.lat!, s.lng!)));
  }

  // =====================================================================
  // AUTENTIKASI
  // =====================================================================

  static String emailDari(String hp) =>
      '${hp.replaceAll(RegExp(r'[^0-9]'), '')}@${Konfig.domainEmail}';

  Future<void> masuk(String hp, String pin) async {
    await _db.auth.signInWithPassword(email: emailDari(hp), password: pin);
    await muatSesi();
  }

  Future<void> daftar({
    required String nama,
    required String hp,
    required String pin,
    required String alamat,
    required int rw,
    LatLng? titik,
  }) async {
    final noHp = hp.replaceAll(RegExp(r'[^0-9]'), '');
    await _db.auth.signUp(
      email: emailDari(noHp),
      password: pin,
      data: {
        'nama': nama,
        'no_hp': noHp,
        'alamat': alamat,
        'rw': rw.toString(),
        'lat': titik?.latitude.toString() ?? '',
        'lng': titik?.longitude.toString() ?? '',
      },
    );
    if (_db.auth.currentSession == null) {
      await _db.auth.signInWithPassword(email: emailDari(noHp), password: pin);
    }
    await muatSesi();
  }

  /// Dipakai splash: lanjutkan sesi yang tersimpan di browser/HP.
  Future<bool> pulihkanSesi() async {
    if (_db.auth.currentSession == null) return false;
    try {
      await muatSesi();
      return saya != null;
    } catch (_) {
      return false;
    }
  }

  Future<void> muatSesi() async {
    await _muatProfil();
    if (saya == null)
      throw Exception(
        'Profil akun tidak ditemukan. Jalankan schema.sql di Supabase.',
      );
    await muat();
    _dengarkanPerubahan();
    if (saya!.peran == Peran.petugas) unawaited(perbaruiPosisi());
  }

  Future<void> keluar() async {
    _jeda?.cancel();
    if (_kanal != null) {
      await _db.removeChannel(_kanal!);
      _kanal = null;
    }
    await _db.auth.signOut();
    saya = null;
    for (final l in <List<Object>>[
      kategori,
      petugas,
      setoran,
      pencairan,
      voucher,
      notif,
      mutasi,
    ]) {
      l.clear();
    }
    saldo.clear();
    notifyListeners();
  }

  Future<void> ubahPin(String lama, String baru) async {
    await _db.auth.signInWithPassword(
      email: emailDari(teleponNasabah),
      password: lama,
    );
    await _db.auth.updateUser(UserAttributes(password: baru));
  }

  // =====================================================================
  // MEMUAT DATA
  // =====================================================================

  Future<void> _muatProfil() async {
    final uid = _db.auth.currentUser?.id;
    if (uid == null) {
      saya = null;
      return;
    }
    final r = await _db.from('profiles').select().eq('id', uid).maybeSingle();
    if (r == null) {
      saya = null;
      return;
    }
    saya = Profil(
      id: r['id'] as String,
      nama: r['nama'] as String? ?? '',
      noHp: r['no_hp'] as String? ?? '',
      peran: peranDari(r['peran'] as String?),
      alamat: r['alamat'] as String? ?? '',
      rw: _int(r['rw']),
      lat: _dbl(r['lat']),
      lng: _dbl(r['lng']),
      wilayah: r['wilayah'] as String? ?? '',
      rwLayanan: ((r['rw_layanan'] as List?) ?? const [])
          .map((e) => (e as num).toInt())
          .toList(),
      saldo: _int(r['saldo']),
    );
  }

  /// Ambil ulang semua data yang boleh dilihat akun ini (diatur RLS).
  Future<void> muat({bool diam = false}) async {
    if (saya == null) return;
    if (!diam) {
      memuat = true;
      notifyListeners();
    }
    try {
      final hasil = await Future.wait<List<Map<String, dynamic>>>([
        _db.from('kategori').select().order('urutan'),
        _db
            .from('profiles')
            .select('id, nama, no_hp, peran, wilayah, rw_layanan, saldo'),
        _db
            .from('setoran')
            .select('*, setoran_item(*)')
            .order('dibuat', ascending: false),
        _db.from('pencairan').select().order('dibuat'),
        _db.from('voucher').select().order('dibuat'),
        _db
            .from('notifikasi')
            .select()
            .eq('user_id', idSaya)
            .order('waktu', ascending: false)
            .limit(50),
        _db
            .from('mutasi_poin')
            .select()
            .eq('nasabah_id', idSaya)
            .order('waktu', ascending: false)
            .limit(30),
      ]);

      kategori
        ..clear()
        ..addAll(hasil[0].map(_kategoriDari));

      _nama.clear();
      _hp.clear();
      saldo.clear();
      petugas.clear();
      for (final p in hasil[1]) {
        final id = p['id'] as String;
        _nama[id] = p['nama'] as String? ?? '';
        _hp[id] = p['no_hp'] as String? ?? '';
        saldo[id] = _int(p['saldo']);
        if (p['peran'] == 'petugas') {
          final nama = p['nama'] as String? ?? '';
          final wil = p['wilayah'] as String? ?? '';
          petugas.add(
            Petugas(
              id: id,
              nama: nama,
              inisial: inisialDari(nama),
              wilayah: wil.isEmpty ? 'Semua RW' : wil,
              rw: ((p['rw_layanan'] as List?) ?? const [])
                  .map((e) => (e as num).toInt())
                  .toList(),
              noHp: p['no_hp'] as String? ?? '',
            ),
          );
        }
      }

      setoran
        ..clear()
        ..addAll(hasil[2].map(_setoranDari));
      pencairan
        ..clear()
        ..addAll(
          hasil[3].map(
            (p) => Pencairan(
              id: p['id'] as String,
              nasabahId: p['nasabah_id'] as String,
              nasabah: _nama[p['nasabah_id']] ?? 'Nasabah',
              poin: _int(p['poin']),
              metode: p['metode'] == 'titip_petugas'
                  ? MetodeTerima.titipPetugas
                  : MetodeTerima.kantor,
              dibuat: _waktu(p['dibuat'])!,
              status: statusPencairanDari(p['status'] as String?),
            ),
          ),
        );
      voucher
        ..clear()
        ..addAll(
          hasil[4].map(
            (v) => Voucher(
              id: v['id'] as String,
              nasabahId: v['nasabah_id'] as String,
              kode: v['kode'] as String,
              nominal: _int(v['nominal']),
              poin: _int(v['poin']),
              dibuat: _waktu(v['dibuat'])!,
              berlakuSampai: _waktu(v['berlaku_sampai'])!,
              terpakai: v['terpakai'] == true,
              tersimpan: v['tersimpan'] == true,
            ),
          ),
        );
      notif
        ..clear()
        ..addAll(hasil[5].map(_notifDari));
      mutasi
        ..clear()
        ..addAll(
          hasil[6].map(
            (m) => Mutasi(
              judul: m['judul'] as String? ?? '',
              ket: m['ket'] as String? ?? '',
              delta: _int(m['delta']),
              waktu: _waktu(m['waktu'])!,
            ),
          ),
        );
    } finally {
      memuat = false;
      notifyListeners();
    }
  }

  /// Realtime: setiap ada perubahan di database, data dimuat ulang.
  void _dengarkanPerubahan() {
    if (_kanal != null) return;
    var kanal = _db.channel('ecobank-$idSaya');
    for (final t in const [
      'setoran',
      'setoran_item',
      'pencairan',
      'voucher',
      'notifikasi',
      'kategori',
      'profiles',
      'mutasi_poin',
    ]) {
      kanal = kanal.onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: t,
        callback: (_) => _jadwalkanMuat(),
      );
    }
    _kanal = kanal.subscribe();
  }

  void _jadwalkanMuat() {
    _jeda?.cancel();
    _jeda = Timer(const Duration(milliseconds: 400), () async {
      try {
        await _muatProfil();
        await muat(diam: true);
      } catch (_) {}
    });
  }

  Future<void> _segarkan() async {
    await _muatProfil();
    await muat(diam: true);
  }

  Future<void> perbaruiPosisi() async {
    try {
      posisiSaya = await Lokasi.ambil();
      notifyListeners();
    } catch (_) {
      // GPS tidak tersedia: jarak ditampilkan "—"
    }
  }

  // =====================================================================
  // AKSI NASABAH
  // =====================================================================

  Future<void> ubahLokasi({
    required String alamat,
    required int rw,
    required LatLng titik,
  }) async {
    await _db.rpc(
      'ubah_lokasi',
      params: {
        'p_alamat': alamat,
        'p_rw': rw,
        'p_lat': titik.latitude,
        'p_lng': titik.longitude,
      },
    );
    await _segarkan();
  }

  Future<String> ajukanSetoran({
    required List<ItemSetoran> items,
    required DateTime tanggal,
    required String slot,
    String catatan = '',
    String? alamat,
    LatLng? titik,
  }) async {
    final id = await _db.rpc(
      'ajukan_setoran',
      params: {
        'p_items': [
          for (final i in items)
            {
              'kategori_id': i.kategoriId,
              'jenis': i.jenis,
              'kemasan': i.kemasan,
              'satuan': i.satuan,
            },
        ],
        'p_tanggal': _tglSql(tanggal),
        'p_slot': slot,
        'p_catatan': catatan,
        'p_alamat': alamat ?? saya?.alamat ?? '',
        'p_lat': titik?.latitude,
        'p_lng': titik?.longitude,
      },
    );
    await _segarkan();
    return id as String;
  }

  /// Mengembalikan id voucher baru.
  Future<String> tukarVoucher(int nominal) async {
    final id = await _db.rpc('tukar_voucher', params: {'p_nominal': nominal});
    await _segarkan();
    return id as String;
  }

  Future<void> tandaiVoucherTersimpan(String id) async {
    await _db.rpc('tandai_voucher_tersimpan', params: {'p_id': id});
    await _segarkan();
  }

  Future<String> ajukanPencairan(int poin, MetodeTerima metode) async {
    final id = await _db.rpc(
      'ajukan_pencairan',
      params: {'p_poin': poin, 'p_metode': metode.kode},
    );
    await _segarkan();
    return id as String;
  }

  Future<void> bacaNotif(Notif n) async {
    if (n.dibaca) return;
    n.dibaca = true;
    notifyListeners();
    await _db.from('notifikasi').update({'dibaca': true}).eq('id', n.id);
  }

  Future<void> bacaSemuaNotif() async {
    for (final n in notif) {
      n.dibaca = true;
    }
    notifyListeners();
    await _db
        .from('notifikasi')
        .update({'dibaca': true})
        .eq('user_id', idSaya)
        .eq('dibaca', false);
  }

  // =====================================================================
  // AKSI PETUGAS
  // =====================================================================

  Future<void> mulaiJemput(String id) async {
    await _db.rpc('mulai_jemput', params: {'p_id': id});
    await _segarkan();
  }

  /// [berat] berisi berat aktual (kg) tiap item sesuai urutan. Mengembalikan poin.
  Future<int> selesaikan(
    String id,
    List<double> berat, {
    bool foto = false,
  }) async {
    final poin = await _db.rpc(
      'selesaikan_setoran',
      params: {'p_id': id, 'p_berat': berat, 'p_foto': foto},
    );
    await _segarkan();
    return _int(poin);
  }

  // =====================================================================
  // AKSI ADMIN
  // =====================================================================

  Future<void> tugaskan(String setoranId, String petugasId) async {
    await _db.rpc(
      'tugaskan',
      params: {'p_setoran': setoranId, 'p_petugas': petugasId},
    );
    await _segarkan();
  }

  Future<int> bagiOtomatis() async {
    final n = await _db.rpc('bagi_otomatis');
    await _segarkan();
    return _int(n);
  }

  Future<void> setujuiPencairan(String id) async {
    await _db.rpc('setujui_pencairan', params: {'p_id': id});
    await _segarkan();
  }

  Future<void> tolakPencairan(String id) async {
    await _db.rpc('tolak_pencairan', params: {'p_id': id});
    await _segarkan();
  }

  Future<void> serahkanPencairan(String id) async {
    await _db.rpc('serahkan_pencairan', params: {'p_id': id});
    await _segarkan();
  }

  Future<void> simpanHarga(Map<String, int> hargaBaru) async {
    await _db.rpc('simpan_harga', params: {'p_harga': hargaBaru});
    await _segarkan();
  }

  // =====================================================================
  // AKSI SUPER ADMIN
  // =====================================================================

  /// Ambil seluruh profil user (dipakai halaman Kelola User Super Admin).
  Future<List<Profil>> muatSemuaUser() async {
    final rows = await _db
        .from('profiles')
        .select(
          'id, nama, no_hp, peran, alamat, rw, lat, lng, wilayah, rw_layanan, saldo',
        )
        .order('dibuat', ascending: false);
    return (rows as List).map((raw) {
      final r = Map<String, dynamic>.from(raw as Map);
      return Profil(
        id: r['id'] as String,
        nama: r['nama'] as String? ?? '',
        noHp: r['no_hp'] as String? ?? '',
        peran: peranDari(r['peran'] as String?),
        alamat: r['alamat'] as String? ?? '',
        rw: _int(r['rw']),
        lat: _dbl(r['lat']),
        lng: _dbl(r['lng']),
        wilayah: r['wilayah'] as String? ?? '',
        rwLayanan: ((r['rw_layanan'] as List?) ?? const [])
            .map((e) => (e as num).toInt())
            .toList(),
        saldo: _int(r['saldo']),
      );
    }).toList();
  }

  /// Ubah peran & (opsional) wilayah petugas melalui RPC server.
  Future<void> ubahPeranUser({
    required String userId,
    required Peran peranBaru,
    String wilayah = '',
    List<int> rwLayanan = const [],
  }) async {
    final kodePeran = peranBaru == Peran.superAdmin
        ? 'super_admin'
        : peranBaru.name;
    await _db.rpc(
      'ubah_peran_user',
      params: {
        'p_user': userId,
        'p_peran': kodePeran,
        'p_wilayah': wilayah,
        'p_rw_layanan': rwLayanan,
      },
    );
    await _segarkan();
  }

  // =====================================================================
  // KONVERSI DATA
  // =====================================================================

  static const _ikonKategori = {
    'plastik': Icons.local_drink_outlined,
    'kertas': Icons.inventory_2_outlined,
    'logam': Icons.hardware_outlined,
    'kaca': Icons.wine_bar_outlined,
    'dapur': Icons.delete_outline,
  };
  static const _tintKategori = {
    'plastik': Color(0xFFEAF2FE),
    'kertas': Color(0xFFFEF3E2),
    'logam': Color(0xFFEEF0F2),
    'kaca': Color(0xFFE3F5F1),
    'dapur': Color(0xFFF1EEE9),
  };
  static const _inkKategori = {
    'plastik': Color(0xFF1E40AF),
    'kertas': Color(0xFF9A4A07),
    'logam': Color(0xFF374151),
    'kaca': Color(0xFF0F766E),
    'dapur': Color(0xFF5B4B3A),
  };

  Kategori _kategoriDari(Map<String, dynamic> k) {
    final id = k['id'] as String;
    return Kategori(
      id: id,
      nama: k['nama'] as String? ?? id,
      namaPendek: k['nama_pendek'] as String? ?? id,
      contoh: k['contoh'] as String? ?? '',
      hargaPerKg: _int(k['harga_per_kg']),
      jenis: ((k['jenis'] as List?) ?? const ['Lainnya'])
          .map((e) => e.toString())
          .toList(),
      satuan: k['satuan'] as String? ?? 'Karung',
      icon: _ikonKategori[id] ?? Icons.recycling,
      tint: _tintKategori[id] ?? AppColors.hijauMuda,
      ink: _inkKategori[id] ?? AppColors.hijauTua,
      residu: k['residu'] == true,
    );
  }

  Setoran _setoranDari(Map<String, dynamic> s) {
    final itemsJson =
        ((s['setoran_item'] as List?) ?? const [])
            .cast<Map<String, dynamic>>()
            .toList()
          ..sort((a, b) => _int(a['urutan']).compareTo(_int(b['urutan'])));
    final nasabahId = s['nasabah_id'] as String;
    return Setoran(
      id: s['id'] as String,
      nasabahId: nasabahId,
      nasabah: _nama[nasabahId] ?? 'Nasabah',
      telepon: _hp[nasabahId] ?? '',
      alamat: s['alamat'] as String? ?? '',
      rw: _int(s['rw']),
      lat: _dbl(s['lat']),
      lng: _dbl(s['lng']),
      items: [
        for (final i in itemsJson)
          ItemSetoran(
            kategoriId: i['kategori_id'] as String,
            jenis: i['jenis'] as String? ?? '',
            kemasan: _int(i['kemasan']),
            satuan: i['satuan'] as String? ?? '',
            beratKg: _dbl(i['berat_kg']),
          ),
      ],
      tanggal: DateTime.parse(s['tanggal'] as String),
      slot: s['slot'] as String? ?? '',
      dibuat: _waktu(s['dibuat'])!,
      catatan: s['catatan'] as String? ?? '',
      status: statusDari(s['status'] as String?),
      petugasId: s['petugas_id'] as String?,
      dijemputPada: _waktu(s['dijemput_pada']),
      selesaiPada: _waktu(s['selesai_pada']),
      nilai: _int(s['nilai']),
      poin: _int(s['poin']),
      fotoTimbangan: s['foto_timbangan'] == true,
    );
  }

  Notif _notifDari(Map<String, dynamic> n) {
    final jenis = n['jenis'] as String? ?? 'info';
    IconData ikon;
    Color tint;
    Color ink;
    switch (jenis) {
      case 'kirim':
        ikon = Icons.send_outlined;
        tint = AppColors.kuningBg;
        ink = AppColors.kuning;
        break;
      case 'jemput':
        ikon = Icons.local_shipping_outlined;
        tint = AppColors.biruBg;
        ink = AppColors.biru;
        break;
      case 'poin':
        ikon = Icons.stars_outlined;
        tint = AppColors.hijauBg;
        ink = AppColors.hijauStatus;
        break;
      case 'voucher':
        ikon = Icons.storefront_outlined;
        tint = AppColors.kopdesBg;
        ink = AppColors.kopdes;
        break;
      case 'pencairan':
        ikon = Icons.payments_outlined;
        tint = AppColors.biruBg;
        ink = AppColors.biru;
        break;
      case 'tolak':
        ikon = Icons.undo;
        tint = AppColors.merahBg;
        ink = AppColors.merah;
        break;
      case 'tugas':
        ikon = Icons.assignment_outlined;
        tint = AppColors.hijauMuda;
        ink = AppColors.hijauTua;
        break;
      default:
        ikon = Icons.notifications_none;
        tint = AppColors.abuBg;
        ink = AppColors.teks;
    }
    final tujuan = switch (n['tujuan']) {
      'setoran' => TujuanNotif.setoran,
      'voucher' => TujuanNotif.voucher,
      'poin' => TujuanNotif.poin,
      _ => TujuanNotif.none,
    };
    return Notif(
      id: _int(n['id']),
      judul: n['judul'] as String? ?? '',
      isi: n['isi'] as String? ?? '',
      waktu: _waktu(n['waktu'])!,
      ikon: ikon,
      tint: tint,
      ink: ink,
      tujuan: tujuan,
      refId: n['ref_id'] as String?,
      dibaca: n['dibaca'] == true,
    );
  }
}

/// Menyediakan [AppState] ke seluruh widget di bawahnya.
class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child})
    : super(notifier: state);

  /// Dipakai di build(): widget ikut diperbarui saat data berubah.
  static AppState of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;

  /// Dipakai di event handler (onPressed, dsb.).
  static AppState read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
