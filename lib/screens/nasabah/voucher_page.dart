import 'package:flutter/material.dart';

import '../../data/app_state.dart';
import '../../theme.dart';
import '../../utils.dart';
import '../../widgets/common.dart';

/// Voucher Kopdes + QR yang bisa disimpan ke galeri.
class VoucherPage extends StatelessWidget {
  const VoucherPage({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final v = s.voucherById(id);
    if (v == null) {
      return const Scaffold(
        backgroundColor: AppColors.hijauTua,
        body: Center(child: CircularProgressIndicator(color: Colors.white)),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.hijauTua,
      appBar: AppBar(
        backgroundColor: AppColors.hijauTua,
        foregroundColor: Colors.white,
        title: const Text('Voucher Kopdes', style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w700)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        children: [
          Container(
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24)),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
                  child: Column(
                    children: [
                      const Pill('Kopdes Merah Putih · Desa Sukamaju', bg: AppColors.kopdesBg, fg: Color(0xFF9A4A07)),
                      const SizedBox(height: 10),
                      const Text('Voucher belanja', style: TextStyle(fontSize: 13, color: AppColors.teksAbu)),
                      Text(rupiah(v.nominal), style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w800)),
                      Text('Ditukar dengan ${v.poin} poin · ${tglPendek(v.dibuat)}', style: const TextStyle(fontSize: 12, color: AppColors.teksAbu)),
                    ],
                  ),
                ),
                // garis sobekan tiket
                SizedBox(
                  height: 20,
                  child: Stack(
                    clipBehavior: Clip.none,
                    alignment: Alignment.center,
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                        child: Row(
                          children: List.generate(
                            24,
                            (i) => Expanded(
                              child: Container(
                                height: 2,
                                margin: const EdgeInsets.symmetric(horizontal: 2),
                                color: const Color(0xFFDDE6DE),
                              ),
                            ),
                          ),
                        ),
                      ),
                      Positioned(left: -10, child: _lubang()),
                      Positioned(right: -10, child: _lubang()),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 22),
                  child: Column(
                    children: [
                      QrKode(v.kode),
                      const SizedBox(height: 12),
                      Text(v.kode, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, letterSpacing: 2)),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        alignment: WrapAlignment.center,
                        children: [
                          v.terpakai
                              ? const Pill('Sudah dipakai', bg: AppColors.abuBg, fg: Color(0xFF4B5563))
                              : const Pill('Belum dipakai', bg: AppColors.hijauBg, fg: AppColors.hijauStatus),
                          Pill('Berlaku s.d. ${tglPendek(v.berlakuSampai)}', bg: AppColors.latar, fg: const Color(0xFF3C4B40)),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: SizedBox(
                              height: 48,
                              child: v.tersimpan
                                  ? OutlinedButton.icon(
                                      onPressed: () => toast(context, 'Gambar QR disimpan ulang ke Galeri'),
                                      icon: const Icon(Icons.check, size: 18),
                                      label: const Text('Tersimpan'),
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: AppColors.hijauTua,
                                        backgroundColor: AppColors.hijauMuda,
                                        side: const BorderSide(color: AppColors.hijau, width: 1.5),
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                                      ),
                                    )
                                  : FilledButton.icon(
                                      onPressed: () => jalankan(
                                        context,
                                        () => s.tandaiVoucherTersimpan(v.id),
                                        sukses: 'Gambar QR disimpan ke Galeri (EcoBank_${v.kode}.png)',
                                      ),
                                      icon: const Icon(Icons.download, size: 18),
                                      label: const Text('Simpan ke Galeri'),
                                      style: FilledButton.styleFrom(
                                        backgroundColor: AppColors.hijau,
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                                      ),
                                    ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: SizedBox(
                              height: 48,
                              child: OutlinedButton.icon(
                                onPressed: () => bukaUrl(context, 'https://wa.me/?text=${Uri.encodeComponent('Voucher Kopdes EcoBank ${rupiah(v.nominal)} · kode ${v.kode}')}'),
                                icon: const Icon(Icons.ios_share, size: 18),
                                label: const Text('Bagikan'),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColors.teks,
                                  side: const BorderSide(color: AppColors.garisInput),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Simpan gambar QR agar tetap bisa ditunjukkan ke kasir walau tanpa sinyal.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 11, color: AppColors.teksAbu),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: AppColors.hijauGelap, borderRadius: BorderRadius.circular(18)),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('CARA PAKAI DI KOPDES', style: TextStyle(color: AppColors.hijauPucat, fontSize: 12, fontWeight: FontWeight.w700, letterSpacing: 0.4)),
                SizedBox(height: 12),
                _Langkah(1, 'Belanja kebutuhan di Kopdes Merah Putih desamu.'),
                _Langkah(2, 'Tunjukkan QR atau kode voucher ke kasir saat membayar.'),
                _Langkah(3, 'Kasir mencatat kode; sisa tagihan dibayar tunai. Voucher hanya bisa dipakai sekali.'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _lubang() => Container(
        width: 20,
        height: 20,
        decoration: const BoxDecoration(color: AppColors.hijauTua, shape: BoxShape.circle),
      );
}

class _Langkah extends StatelessWidget {
  const _Langkah(this.no, this.teks);

  final int no;
  final String teks;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 12,
            backgroundColor: AppColors.hijauSedang,
            child: Text('$no', style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w800)),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(teks, style: const TextStyle(color: Colors.white, fontSize: 13, height: 1.5))),
        ],
      ),
    );
  }
}
