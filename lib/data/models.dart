import 'package:flutter/material.dart';

enum Peran { nasabah, petugas, admin, superAdmin }

Peran peranDari(String? s) {
  switch (s) {
    case 'petugas':
      return Peran.petugas;
    case 'admin':
      return Peran.admin;
    case 'super_admin':
      return Peran.superAdmin;
    default:
      return Peran.nasabah;
  }
}

/// Siklus status transaksi: Diajukan -> Dijemput -> Selesai.
enum StatusSetoran { diajukan, dijemput, selesai }

StatusSetoran statusDari(String? s) {
  switch (s) {
    case 'dijemput':
      return StatusSetoran.dijemput;
    case 'selesai':
      return StatusSetoran.selesai;
    default:
      return StatusSetoran.diajukan;
  }
}

extension StatusSetoranLabel on StatusSetoran {
  String get label {
    switch (this) {
      case StatusSetoran.diajukan:
        return 'Diajukan';
      case StatusSetoran.dijemput:
        return 'Dijemput';
      case StatusSetoran.selesai:
        return 'Selesai';
    }
  }
}

String inisialDari(String nama) {
  final kata = nama.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
  if (kata.isEmpty) return '?';
  return kata.take(2).map((w) => w[0].toUpperCase()).join();
}

/// Profil akun yang sedang login.
class Profil {
  Profil({
    required this.id,
    required this.nama,
    required this.noHp,
    required this.peran,
    this.alamat = '',
    this.rw = 0,
    this.lat,
    this.lng,
    this.wilayah = '',
    this.rwLayanan = const [],
    this.saldo = 0,
  });

  final String id;
  final String nama;
  final String noHp;
  final Peran peran;
  final String alamat;
  final int rw;
  final double? lat;
  final double? lng;
  final String wilayah;
  final List<int> rwLayanan;
  final int saldo;
}

class Kategori {
  Kategori({
    required this.id,
    required this.nama,
    required this.namaPendek,
    required this.contoh,
    required this.hargaPerKg,
    required this.jenis,
    required this.satuan,
    required this.icon,
    required this.tint,
    required this.ink,
    this.residu = false,
  });

  final String id;
  final String nama;
  final String namaPendek;
  final String contoh;
  int hargaPerKg; // nilai jual ke pengepul, diatur admin
  final List<String> jenis;
  final String satuan;
  final IconData icon;
  final Color tint;
  final Color ink;
  final bool residu; // sampah dapur/residu: tidak dapat poin

  /// 1 poin = Rp100 nilai jual.
  int get poinPerKg => hargaPerKg ~/ 100;
}

class ItemSetoran {
  ItemSetoran({
    required this.kategoriId,
    required this.jenis,
    required this.kemasan,
    required this.satuan,
    this.beratKg,
  });

  final String kategoriId;
  final String jenis;
  final int kemasan;
  final String satuan;
  double? beratKg; // diisi petugas saat penimbangan

  String get kemasanLabel => '$kemasan $satuan';
}

class Setoran {
  Setoran({
    required this.id,
    required this.nasabahId,
    required this.nasabah,
    required this.telepon,
    required this.alamat,
    required this.rw,
    required this.items,
    required this.tanggal,
    required this.slot,
    required this.dibuat,
    this.lat,
    this.lng,
    this.catatan = '',
    this.status = StatusSetoran.diajukan,
    this.petugasId,
    this.dijemputPada,
    this.selesaiPada,
    this.nilai = 0,
    this.poin = 0,
    this.fotoTimbangan = false,
  });

  final String id;
  final String nasabahId;
  final String nasabah;
  final String telepon;
  final String alamat;
  final int rw;
  final double? lat;
  final double? lng;
  final List<ItemSetoran> items;
  final DateTime tanggal;
  final String slot;
  final DateTime dibuat;
  final String catatan;
  StatusSetoran status;
  String? petugasId;
  DateTime? dijemputPada;
  DateTime? selesaiPada;
  int nilai;
  int poin;
  bool fotoTimbangan;

  bool get punyaTitik => lat != null && lng != null;

  double get totalBerat => items.fold(0.0, (a, i) => a + (i.beratKg ?? 0));
}

class Petugas {
  const Petugas({
    required this.id,
    required this.nama,
    required this.inisial,
    required this.wilayah,
    required this.rw,
    this.noHp = '',
  });

  final String id;
  final String nama;
  final String inisial;
  final String wilayah;
  final List<int> rw;
  final String noHp;

  bool melayani(int nomorRw) => rw.isEmpty || rw.contains(nomorRw);
}

enum StatusPencairan { menunggu, disetujui, diserahkan, ditolak }

StatusPencairan statusPencairanDari(String? s) {
  switch (s) {
    case 'disetujui':
      return StatusPencairan.disetujui;
    case 'diserahkan':
      return StatusPencairan.diserahkan;
    case 'ditolak':
      return StatusPencairan.ditolak;
    default:
      return StatusPencairan.menunggu;
  }
}

enum MetodeTerima { kantor, titipPetugas }

extension MetodeTerimaLabel on MetodeTerima {
  String get kode => this == MetodeTerima.kantor ? 'kantor' : 'titip_petugas';
  String get judul => this == MetodeTerima.kantor
      ? 'Ambil di Kantor Bank Sampah'
      : 'Titip ke petugas saat jemput berikutnya';
  String get keterangan => this == MetodeTerima.kantor
      ? 'Senin–Sabtu, 08:00–15:00 · tunjukkan kode'
      : 'Diserahkan bersama penjemputan sampah';
}

class Pencairan {
  Pencairan({
    required this.id,
    required this.nasabahId,
    required this.nasabah,
    required this.poin,
    required this.metode,
    required this.dibuat,
    this.status = StatusPencairan.menunggu,
  });

  final String id;
  final String nasabahId;
  final String nasabah;
  final int poin;
  final MetodeTerima metode;
  final DateTime dibuat;
  StatusPencairan status;

  int get rupiah => poin * 100;
  bool get aktif =>
      status == StatusPencairan.menunggu || status == StatusPencairan.disetujui;
}

class Voucher {
  Voucher({
    required this.id,
    required this.nasabahId,
    required this.kode,
    required this.nominal,
    required this.poin,
    required this.dibuat,
    required this.berlakuSampai,
    this.terpakai = false,
    this.tersimpan = false,
  });

  final String id;
  final String nasabahId;
  final String kode;
  final int nominal;
  final int poin;
  final DateTime dibuat;
  final DateTime berlakuSampai;
  bool terpakai;
  bool tersimpan;
}

enum TujuanNotif { none, setoran, voucher, poin }

class Notif {
  Notif({
    required this.id,
    required this.judul,
    required this.isi,
    required this.waktu,
    required this.ikon,
    required this.tint,
    required this.ink,
    this.tujuan = TujuanNotif.none,
    this.refId,
    this.dibaca = false,
  });

  final int id;
  final String judul;
  final String isi;
  final DateTime waktu;
  final IconData ikon;
  final Color tint;
  final Color ink;
  final TujuanNotif tujuan;
  final String? refId;
  bool dibaca;
}

class Mutasi {
  Mutasi({required this.judul, required this.ket, required this.delta, required this.waktu});

  final String judul;
  final String ket;
  final int delta;
  final DateTime waktu;
}
