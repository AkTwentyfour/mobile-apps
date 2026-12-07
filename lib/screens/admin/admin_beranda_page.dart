import 'package:flutter/material.dart';

import '../../data/app_state.dart';
import '../../data/models.dart';
import '../../theme.dart';
import '../../utils.dart';
import '../../widgets/common.dart';
import '../login_page.dart';

class AdminBerandaPage extends StatelessWidget {
  const AdminBerandaPage({super.key, required this.keTab});

  final ValueChanged<int> keTab;

  Future<void> _keluar(BuildContext context) async {
    final ya = await konfirmasiKeluar(context, 'Tugas yang sudah dibagikan dan persetujuan pencairan tetap tersimpan.');
    if (!ya || !context.mounted) return;
    await jalankan(context, () => AppScope.read(context).keluar());
    if (!context.mounted) return;
    Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const LoginPage()), (r) => false);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final diajukan = s.setoran.where((x) => x.status == StatusSetoran.diajukan).length;
    final dijemput = s.setoran.where((x) => x.status == StatusSetoran.dijemput).length;
    final belum = s.belumDitugaskan.length;
    final menunggu = s.pencairan.where((p) => p.status == StatusPencairan.menunggu).toList();
    final totalMenunggu = menunggu.fold<int>(0, (a, p) => a + p.rupiah);

    // Sampah terkumpul dari setoran yang sudah selesai ditimbang
    final beratPerKat = <String, double>{for (final k in s.kategori) k.id: 0};
    var nilai = 0;
    var poin = 0;
    for (final x in s.setoran.where((x) => x.status == StatusSetoran.selesai)) {
      for (final i in x.items) {
        beratPerKat[i.kategoriId] = (beratPerKat[i.kategoriId] ?? 0) + (i.beratKg ?? 0);
      }
      nilai += x.nilai;
      poin += x.poin;
    }
    final totalKg = beratPerKat.values.fold<double>(0, (a, b) => a + b);
    final maks = beratPerKat.values.fold<double>(0.1, (a, b) => b > a ? b : a);
    const warnaBar = {
      'plastik': Color(0xFF1E40AF),
      'kertas': Color(0xFFB45309),
      'logam': Color(0xFF4B5563),
      'kaca': Color(0xFF0F766E),
      'dapur': Color(0xFF8A7766),
    };
    final voucherTerbit = s.voucher.length;
    final nilaiVoucher = s.voucher.fold<int>(0, (a, v) => a + v.nominal);

    return Column(
      children: [
        HeaderHijau(
          inisial: inisialDari(s.namaAdmin),
          judul: 'Halo, ${s.namaAdmin}',
          sub: 'Admin · Bank Sampah',
          trailing: Material(
            color: AppColors.hijauSedang,
            borderRadius: BorderRadius.circular(14),
            child: IconButton(
              tooltip: 'Keluar',
              icon: const Icon(Icons.logout, color: Colors.white, size: 20),
              onPressed: () => _keluar(context),
            ),
          ),
          bawah: Row(
            children: [
              Expanded(child: StatKotak(nilai: '$diajukan', label: 'Diajukan')),
              const SizedBox(width: 8),
              Expanded(child: StatKotak(nilai: '$dijemput', label: 'Sedang dijemput')),
              const SizedBox(width: 8),
              Expanded(child: StatKotak(nilai: '${s.selesaiHariIni}', label: 'Selesai hari ini')),
            ],
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () => s.muat(diam: true),
            child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            children: [
              const LabelSeksi('Perlu tindakan'),
              const SizedBox(height: 10),
              _KartuTindakan(
                angka: belum,
                judul: 'Setoran belum ditugaskan',
                sub: 'Bagi ke petugas sesuai wilayah & beban',
                onTap: () => keTab(1),
              ),
              const SizedBox(height: 10),
              _KartuTindakan(
                angka: menunggu.length,
                judul: 'Pencairan tunai menunggu',
                sub: menunggu.isEmpty ? 'Tidak ada pengajuan baru' : 'Total ${rupiah(totalMenunggu)} · perlu persetujuan',
                onTap: () => keTab(2),
              ),
              const SizedBox(height: 16),
              Kartu(
                child: Column(
                  children: [
                    Row(
                      children: [
                        const Expanded(child: Text('Sampah terkumpul', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700))),
                        Text('${kg(totalKg)} kg', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.hijauTeks)),
                      ],
                    ),
                    const SizedBox(height: 12),
                    for (final k in s.kategori) ...[
                      Row(
                        children: [
                          Expanded(child: Text(k.nama, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600))),
                          Text(
                            k.residu
                                ? '${kg(beratPerKat[k.id]!)} kg · 0 poin'
                                : '${kg(beratPerKat[k.id]!)} kg · ${rupiah(beratPerKat[k.id]! * k.hargaPerKg)}',
                            style: const TextStyle(fontSize: 12, color: AppColors.teksAbu),
                          ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: beratPerKat[k.id]! / maks,
                          minHeight: 8,
                          backgroundColor: const Color(0xFFEEF2EE),
                          color: warnaBar[k.id],
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                    const Divider(height: 14),
                    BarisInfo('Nilai jual ke pengepul', rupiah(nilai), tebal: true),
                    BarisInfo('Poin dibagikan ke nasabah', '${angka(poin)} poin', tebal: true, warnaNilai: AppColors.hijauTeks),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Kartu(
                color: AppColors.kopdesBg,
                borderColor: AppColors.kopdesGaris,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Rekap voucher Kopdes', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xFF5C3305))),
                          const SizedBox(height: 2),
                          Text(
                            '$voucherTerbit voucher terbit · ${rupiah(nilaiVoucher)} untuk penagihan ke Kopdes Merah Putih',
                            style: const TextStyle(fontSize: 12, height: 1.4, color: AppColors.kopdes),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      onPressed: () => toast(context, 'Rekap voucher Kopdes (PDF) diunduh'),
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: const Color(0xFF5C3305),
                        minimumSize: const Size(0, 40),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: const Text('Unduh'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              LabelSeksi(
                'Petugas aktif',
                trailing: TextButton(onPressed: () => keTab(1), child: const Text('Bagi tugas', style: TextStyle(fontWeight: FontWeight.w700))),
              ),
              for (final p in s.petugas)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Kartu(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    radius: 14,
                    child: Row(
                      children: [
                        Avatar(p.inisial, bg: AppColors.hijauMuda, fg: AppColors.hijauTua, size: 40),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(p.nama, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                              Text(p.wilayah, style: const TextStyle(fontSize: 11, color: AppColors.teksAbu)),
                            ],
                          ),
                        ),
                        _pillBeban(s.bebanPetugas(p.id)),
                      ],
                    ),
                  ),
                ),
              if (s.petugas.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: KotakInfo('Belum ada petugas. Daftarkan akun lalu ubah perannya menjadi petugas (supabase/seed_demo.sql).'),
                ),
            ],
          ),
          ),
        ),
      ],
    );
  }
}

Widget _pillBeban(int n) {
  if (n == 0) return const Pill('Kosong', bg: AppColors.hijauBg, fg: AppColors.hijauStatus);
  if (n == 1) return const Pill('1 tugas aktif', bg: AppColors.biruBg, fg: AppColors.biru);
  return Pill('$n tugas aktif', bg: AppColors.kuningBg, fg: AppColors.kuning);
}

class _KartuTindakan extends StatelessWidget {
  const _KartuTindakan({required this.angka, required this.judul, required this.sub, required this.onTap});

  final int angka;
  final String judul;
  final String sub;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ada = angka > 0;
    return Kartu(
      onTap: onTap,
      borderColor: ada ? const Color(0xFFE8B44C) : AppColors.garis,
      borderWidth: ada ? 1.5 : 1,
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: ada ? AppColors.kuningBg : AppColors.hijauBg, borderRadius: BorderRadius.circular(12)),
            child: Text('$angka', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: ada ? AppColors.kuning : AppColors.hijauStatus)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(judul, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text(sub, style: const TextStyle(fontSize: 12, color: AppColors.teksAbu)),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, color: AppColors.teksAbu),
        ],
      ),
    );
  }
}
