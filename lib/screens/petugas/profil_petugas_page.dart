import 'package:flutter/material.dart';

import '../../data/app_state.dart';
import '../../data/models.dart';
import '../../theme.dart';
import '../../utils.dart';
import '../../widgets/common.dart';
import '../login_page.dart';

class ProfilPetugasPage extends StatelessWidget {
  const ProfilPetugasPage({super.key});

  Future<void> _keluar(BuildContext context) async {
    final ya = await konfirmasiKeluar(context, 'Pastikan tidak ada tugas berstatus Dijemput yang belum diselesaikan sebelum keluar.');
    if (!ya || !context.mounted) return;
    await jalankan(context, () => AppScope.read(context).keluar());
    if (!context.mounted) return;
    Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const LoginPage()), (r) => false);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final me = s.petugasLogin;
    final selesai = s.tugasPetugas(me.id, StatusSetoran.selesai).reversed.toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Profil'), shape: const Border(bottom: BorderSide(color: AppColors.garis))),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(color: AppColors.hijauTua, borderRadius: BorderRadius.circular(20)),
            child: Row(
              children: [
                Avatar(me.inisial, bg: Colors.white, fg: AppColors.hijauTua, size: 56),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(me.nama, style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 3),
                      Text('Petugas · Wilayah ${me.wilayah}', style: const TextStyle(color: AppColors.hijauPucat, fontSize: 12)),
                      Text(me.noHp, style: const TextStyle(color: AppColors.hijauPucat, fontSize: 12)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Kartu(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                MenuBaris(
                  icon: Icons.assignment_turned_in_outlined,
                  judul: 'Riwayat tugas',
                  sub: '${selesai.length} tugas sudah diselesaikan',
                  onTap: () => bukaLembar(
                    context,
                    judul: 'Riwayat tugas',
                    isi: (ctx) => Column(
                      children: [
                        if (selesai.isEmpty) const Text('Belum ada tugas selesai.', style: TextStyle(color: AppColors.teksAbu)),
                        for (final x in selesai)
                          Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(color: AppColors.latar, borderRadius: BorderRadius.circular(12)),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text('${x.nasabah} · ${waktuRelatif(x.selesaiPada ?? x.tanggal)}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                                      Text(
                                        '${x.items.map((i) => s.kat(i.kategoriId).namaPendek).join(' + ')} ${kg(x.totalBerat)} kg',
                                        style: const TextStyle(fontSize: 12, color: AppColors.teksAbu),
                                      ),
                                    ],
                                  ),
                                ),
                                Text('+${x.poin} poin', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.hijauTeks)),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                MenuBaris(
                  icon: Icons.map_outlined,
                  judul: 'Wilayah tugas',
                  sub: me.wilayah,
                  onTap: () => bukaLembar(
                    context,
                    judul: 'Wilayah tugas',
                    isi: (ctx) => Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        BarisInfo('Wilayah', me.wilayah),
                        const BarisInfo('Jam jemput', 'Senin–Sabtu, 08:00–17:00'),
                        const BarisInfo('Gudang setor', 'Bank Sampah Unit RW 04'),
                        const SizedBox(height: 8),
                        const KotakInfo('Setoran dari wilayah ini dibagikan admin ke daftar "Tugas Saya".'),
                      ],
                    ),
                  ),
                ),
                MenuBaris(
                  icon: Icons.lock_outline,
                  judul: 'Ubah PIN',
                  sub: 'Keamanan akun',
                  garisBawah: false,
                  onTap: () => bukaLembar(context, judul: 'Ubah PIN', isi: formUbahPin),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          TombolKedua(label: 'Keluar', icon: Icons.logout, warna: AppColors.merah, onPressed: () => _keluar(context)),
        ],
      ),
    );
  }
}
