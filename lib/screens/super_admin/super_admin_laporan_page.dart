import 'package:flutter/material.dart';

import '../../data/app_state.dart';
import '../../data/models.dart';
import '../../theme.dart';
import '../../utils.dart';
import '../../widgets/common.dart';

class SuperAdminLaporanPage extends StatelessWidget {
  const SuperAdminLaporanPage({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final selesai = s.setoran.where((e) => e.status == StatusSetoran.selesai).toList();
    final totalKg = selesai.fold(0.0, (a, e) => a + e.totalBerat);
    final totalPoin = selesai.fold(0, (a, e) => a + e.poin);
    final totalNilai = selesai.fold(0, (a, e) => a + e.nilai);

    final cairDiserahkan = s.pencairan
        .where((p) => p.status == StatusPencairan.diserahkan)
        .fold(0, (a, p) => a + p.rupiah);

    // Hitung berat sampah terkumpul per kategori
    final Map<String, double> beratPerKat = {};
    for (final st in selesai) {
      for (final item in st.items) {
        beratPerKat[item.kategoriId] = (beratPerKat[item.kategoriId] ?? 0) + (item.beratKg ?? 0);
      }
    }

    return Column(
      children: [
        HeaderHijau(
          inisial: inisialDari(s.namaAdmin),
          judul: 'Laporan Global',
          sub: 'Ringkasan operasional EcoBank',
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () => s.muat(diam: true),
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Row(
                  children: [
                    Expanded(child: StatKotak(nilai: '${selesai.length}', label: 'Setoran Selesai')),
                    const SizedBox(width: 10),
                    Expanded(child: StatKotak(nilai: '${kg(totalKg)} kg', label: 'Sampah Terkumpul')),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(child: StatKotak(nilai: angka(totalPoin), label: 'Total Poin Masuk')),
                    const SizedBox(width: 10),
                    Expanded(child: StatKotak(nilai: rupiah(cairDiserahkan), label: 'Sudah Dicairkan')),
                  ],
                ),
                const SizedBox(height: 18),
                const LabelSeksi('Ringkasan Keuangan'),
                const SizedBox(height: 8),
                Kartu(
                  child: Column(
                    children: [
                      BarisInfo('Estimasi Nilai Sampah', rupiah(totalNilai), tebal: true),
                      const Divider(height: 18),
                      BarisInfo('Jumlah Petugas Aktif', '${s.petugas.length} orang'),
                      const SizedBox(height: 6),
                      BarisInfo('Total Pengajuan Pencairan', '${s.pencairan.length} transaksi'),
                      const SizedBox(height: 6),
                      BarisInfo('Total Voucher Diterbitkan', '${s.voucher.length} voucher'),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                const LabelSeksi('Berat Terkumpul per Kategori'),
                const SizedBox(height: 8),
                if (s.kategori.isEmpty)
                  const KotakInfo('Belum ada data kategori.')
                else
                  Kartu(
                    child: Column(
                      children: s.kategori.map((k) {
                        final b = beratPerKat[k.id] ?? 0;
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Row(
                            children: [
                              KategoriIkon(k, size: 34),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(k.nama, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                              ),
                              Text('${kg(b)} kg', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}