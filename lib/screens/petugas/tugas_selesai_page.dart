import 'package:flutter/material.dart';

import '../../data/app_state.dart';
import '../../data/models.dart';
import '../../theme.dart';
import '../../utils.dart';
import '../../widgets/common.dart';

class TugasSelesaiPage extends StatelessWidget {
  const TugasSelesaiPage({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final x = s.cariSetoran(id);
    if (x == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 40, 20, 20),
          children: [
            Center(
              child: Container(
                width: 96,
                height: 96,
                decoration: const BoxDecoration(color: AppColors.hijauBg, shape: BoxShape.circle),
                child: Center(
                  child: Container(
                    width: 68,
                    height: 68,
                    decoration: const BoxDecoration(color: AppColors.hijauBar, shape: BoxShape.circle),
                    child: const Icon(Icons.check, color: Colors.white, size: 36),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 18),
            const Text('Penjemputan Selesai', textAlign: TextAlign.center, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            const Text(
              'Berat tercatat per kategori, poin otomatis masuk ke akun nasabah.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, height: 1.5, color: AppColors.teksAbu),
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(color: AppColors.hijauTua, borderRadius: BorderRadius.circular(20)),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Poin masuk ke ${x.nasabah}', style: const TextStyle(color: AppColors.hijauPucat, fontSize: 12)),
                        const SizedBox(height: 4),
                        Text('+${x.poin} Poin', style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w800)),
                      ],
                    ),
                  ),
                  const Pill('Selesai', bg: AppColors.hijauBg, fg: AppColors.hijauStatus),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Kartu(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const LabelSeksi('Ringkasan transaksi'),
                  const SizedBox(height: 8),
                  BarisInfo('No. transaksi', x.id),
                  for (final i in x.items)
                    BarisInfo(
                      '${s.kat(i.kategoriId).namaPendek} · ${kg(i.beratKg ?? 0)} kg',
                      s.kat(i.kategoriId).residu ? '0 poin' : rupiah((i.beratKg ?? 0) * s.kat(i.kategoriId).hargaPerKg),
                    ),
                  BarisInfo('Total nilai jual', rupiah(x.nilai), tebal: true),
                  BarisInfo('Foto timbangan', x.fotoTimbangan ? 'Ada' : 'Tidak dilampirkan'),
                  BarisInfo('Diselesaikan', tglJam(x.selesaiPada ?? DateTime.now())),
                  const Divider(height: 20),
                  const ProgressStatus(StatusSetoran.selesai),
                  const SizedBox(height: 6),
                  const Row(
                    children: [
                      Expanded(child: Text('Diajukan', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.kuning))),
                      Expanded(child: Text('Dijemput', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.biru))),
                      Expanded(child: Text('Selesai', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.hijauStatus))),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            TombolUtama(label: 'Kembali ke Daftar Tugas', onPressed: () => Navigator.pop(context)),
          ],
        ),
      ),
    );
  }
}
