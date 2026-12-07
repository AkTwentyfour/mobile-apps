import 'package:flutter/material.dart';

import '../../data/app_state.dart';
import '../../data/models.dart';
import '../../theme.dart';
import '../../utils.dart';
import '../../widgets/common.dart';

/// Persetujuan pencairan poin ke tunai (uang diserahkan manual).
class AdminPencairanPage extends StatefulWidget {
  const AdminPencairanPage({super.key});

  @override
  State<AdminPencairanPage> createState() => _AdminPencairanPageState();
}

class _AdminPencairanPageState extends State<AdminPencairanPage> {
  int _tab = 0;

  static const _grup = [
    [StatusPencairan.menunggu],
    [StatusPencairan.disetujui],
    [StatusPencairan.diserahkan, StatusPencairan.ditolak],
  ];

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    int jumlah(int i) => s.pencairan.where((p) => _grup[i].contains(p.status)).length;
    final list = s.pencairan.where((p) => _grup[_tab].contains(p.status)).toList().reversed.toList();

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 64,
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Persetujuan Pencairan'),
            SizedBox(height: 2),
            Text('Pencairan poin ke tunai, diserahkan manual', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w400, color: AppColors.teksAbu)),
          ],
        ),
      ),
      body: Column(
        children: [
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
            child: TabSegmen(
              label: ['Menunggu (${jumlah(0)})', 'Disetujui (${jumlah(1)})', 'Riwayat (${jumlah(2)})'],
              aktif: _tab,
              onPilih: (i) => setState(() => _tab = i),
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
              children: [
                if (list.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 40),
                    child: Text('Tidak ada pengajuan di tab ini.', textAlign: TextAlign.center, style: TextStyle(color: AppColors.teksAbu)),
                  ),
                for (final p in list)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _kartu(s, p),
                  ),
                const KotakInfo(
                  'Poin nasabah ditahan saat pengajuan dan baru terpotong setelah uang diserahkan. Jika ditolak, poin dikembalikan otomatis.',
                  bg: AppColors.abuBg,
                  fg: Color(0xFF3C4B40),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _kartu(AppState s, Pencairan p) {
    final cukup = s.saldoCukup(p);
    final kurang = p.status == StatusPencairan.menunggu && !cukup;
    final Pill pill;
    switch (p.status) {
      case StatusPencairan.menunggu:
        pill = const Pill('Menunggu', bg: AppColors.kuningBg, fg: AppColors.kuning);
        break;
      case StatusPencairan.disetujui:
        pill = const Pill('Disetujui', bg: AppColors.biruBg, fg: AppColors.biru);
        break;
      case StatusPencairan.diserahkan:
        pill = const Pill('Diserahkan', bg: AppColors.hijauBg, fg: AppColors.hijauStatus);
        break;
      case StatusPencairan.ditolak:
        pill = const Pill('Ditolak', bg: AppColors.merahBg, fg: AppColors.merah);
        break;
    }
    return Kartu(
      borderColor: kurang ? const Color(0xFFF4A59A) : AppColors.garis,
      borderWidth: kurang ? 1.5 : 1,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(p.nasabah, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                    Text('${p.id} · ${waktuRelatif(p.dibuat)}', style: const TextStyle(fontSize: 11, color: AppColors.teksAbu)),
                  ],
                ),
              ),
              pill,
            ],
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(child: Text(rupiah(p.rupiah), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800))),
              Text('${p.poin} poin · saldo ${angka(s.saldoOf(p.nasabahId))}', style: const TextStyle(fontSize: 12, color: AppColors.teksAbu)),
            ],
          ),
          const SizedBox(height: 4),
          Text('Cara terima: ${p.metode.judul}', style: const TextStyle(fontSize: 12, color: Color(0xFF3C4B40))),
          if (kurang) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(color: AppColors.merahBg, borderRadius: BorderRadius.circular(10)),
              child: const Text('Saldo poin tidak cukup untuk pencairan ini.', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFF912018))),
            ),
          ],
          if (p.status == StatusPencairan.menunggu) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 44,
                    child: OutlinedButton(
                      onPressed: () => jalankan(
                        context,
                        () => s.tolakPencairan(p.id),
                        sukses: '${p.id} ditolak · ${p.poin} poin dikembalikan',
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.merah,
                        side: const BorderSide(color: Color(0xFFE7B4A3), width: 1.5),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: const Text('Tolak', style: TextStyle(fontWeight: FontWeight.w700)),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: SizedBox(
                    height: 44,
                    child: FilledButton(
                      onPressed: cukup
                          ? () => jalankan(
                                context,
                                () => s.setujuiPencairan(p.id),
                                sukses: '${p.id} disetujui · nasabah mendapat notifikasi',
                              )
                          : null,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.hijau,
                        disabledBackgroundColor: AppColors.garis,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: const Text('Setujui', style: TextStyle(fontWeight: FontWeight.w700)),
                    ),
                  ),
                ),
              ],
            ),
          ],
          if (p.status == StatusPencairan.disetujui) ...[
            const SizedBox(height: 12),
            TombolUtama(
              label: 'Tandai uang sudah diserahkan',
              icon: Icons.payments_outlined,
              warna: AppColors.biru,
              onPressed: () => jalankan(
                context,
                () => s.serahkanPencairan(p.id),
                sukses: '${rupiah(p.rupiah)} diserahkan ke ${p.nasabah} · poin terpotong',
              ),
            ),
          ],
        ],
      ),
    );
  }
}
