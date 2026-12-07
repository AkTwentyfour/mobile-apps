import 'package:flutter/material.dart';

import '../../data/app_state.dart';
import '../../data/models.dart';
import '../../theme.dart';
import '../../utils.dart';
import 'detail_setoran_page.dart';
import 'voucher_page.dart';

class NotifikasiPage extends StatelessWidget {
  const NotifikasiPage({super.key, required this.keMenuPoin});

  final VoidCallback keMenuPoin;

  void _buka(BuildContext context, AppState s, Notif n) {
    s.bacaNotif(n);
    switch (n.tujuan) {
      case TujuanNotif.setoran:
        Navigator.push(context, MaterialPageRoute(builder: (_) => DetailSetoranPage(id: n.refId!)));
        break;
      case TujuanNotif.voucher:
        Navigator.push(context, MaterialPageRoute(builder: (_) => VoucherPage(id: n.refId!)));
        break;
      case TujuanNotif.poin:
        keMenuPoin();
        break;
      case TujuanNotif.none:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final belum = s.notifBelumDibaca;
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 64,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Notifikasi'),
            const SizedBox(height: 2),
            Text(
              belum > 0 ? '$belum belum dibaca' : 'Semua sudah dibaca',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w400, color: AppColors.teksAbu),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: belum > 0 ? s.bacaSemuaNotif : null,
            child: const Text('Tandai dibaca', style: TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
        shape: const Border(bottom: BorderSide(color: AppColors.garis)),
      ),
      body: s.notif.isEmpty
          ? const Center(child: Text('Belum ada notifikasi', style: TextStyle(color: AppColors.teksAbu)))
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
              itemCount: s.notif.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, i) {
                final n = s.notif[i];
                return Material(
                  color: n.dibaca ? const Color(0xFFF8FAF8) : Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(color: n.dibaca ? const Color(0xFFE6ECE7) : const Color(0xFFCFE0D2), width: n.dibaca ? 1 : 1.5),
                  ),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => _buka(context, s, n),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(color: n.tint, borderRadius: BorderRadius.circular(12)),
                            child: Icon(n.ikon, color: n.ink, size: 20),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(child: Text(n.judul, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700))),
                                    Text(waktuRelatif(n.waktu), style: const TextStyle(fontSize: 11, color: AppColors.teksAbu)),
                                  ],
                                ),
                                const SizedBox(height: 3),
                                Text(n.isi, style: const TextStyle(fontSize: 12, height: 1.5, color: Color(0xFF3C4B40))),
                              ],
                            ),
                          ),
                          if (!n.dibaca)
                            Container(
                              width: 8,
                              height: 8,
                              margin: const EdgeInsets.only(left: 8, top: 6),
                              decoration: const BoxDecoration(color: Color(0xFFC2410C), shape: BoxShape.circle),
                            ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }
}
