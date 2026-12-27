import 'package:flutter/material.dart';

import '../../data/app_state.dart';
import '../../data/models.dart';
import '../../theme.dart';
import '../../utils.dart';
import '../../widgets/common.dart';
import 'detail_setoran_page.dart';
import 'notifikasi_page.dart';
import 'profil_page.dart';
import '../login_page.dart';

class BerandaNasabahPage extends StatelessWidget {
  const BerandaNasabahPage({super.key, required this.keTab});

  final ValueChanged<int> keTab;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final aktif = s.setoranAktifSaya;
    final belum = s.notifBelumDibaca;

    return SafeArea(
      child: RefreshIndicator(
        onRefresh: () => s.muat(diam: true),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
          children: [
            // Header
            Row(
              children: [
                Padding(padding: EdgeInsets.only(bottom: 50)),
                if (!s.sudahLogin)
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: FilledButton.icon(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const LoginPage()),
                        ),
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          foregroundColor: AppColors.hijauTua,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                            side: const BorderSide(
                              color: AppColors.hijauTua, // Warna border
                              width: 1.5, // Ketebalan border
                            ),
                          ),
                        ),
                        icon: const Icon(Icons.login, size: 18),
                        label: const Text('Masuk / Login'),
                      ),
                    ),
                  )
                else ...[
                  InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const ProfilNasabahPage(),
                      ),
                    ),
                    child: Avatar(inisialDari(s.namaNasabah)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Halo, ${s.namaNasabah}',
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          s.rwNasabah > 0
                              ? 'Nasabah · RW ${s.rwNasabah.toString().padLeft(2, '0')}'
                              : 'Nasabah',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.teksAbu,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Material(
                      color: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: const BorderSide(color: Color(0xFFDDE6DE)),
                      ),
                      child: IconButton(
                        tooltip: 'Notifikasi',
                        icon: const Icon(Icons.notifications_none),
                        onPressed: () {
                          if (!s.sudahLogin) {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const LoginPage(),
                              ),
                            );
                            return;
                          }
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => NotifikasiPage(
                                keMenuPoin: () {
                                  Navigator.pop(context);
                                  keTab(2);
                                },
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    if (s.sudahLogin && belum > 0)
                      Positioned(
                        right: 4,
                        top: 4,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 1,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFC2410C),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '$belum',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),

            // Kartu poin
            Container(
              padding: const EdgeInsets.all(20),
              margin: const EdgeInsets.only(top: 10),
              decoration: BoxDecoration(
                color: AppColors.hijauTua,
                borderRadius: BorderRadius.circular(22),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Total Poin EcoBankmu',
                    style: TextStyle(color: AppColors.hijauPucat, fontSize: 13),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        angka(s.poinTersedia),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 32,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const Padding(
                        padding: EdgeInsets.only(left: 6, bottom: 5),
                        child: Text(
                          'Poin',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    s.ditahanSaya > 0
                        ? 'Setara ${rupiah(s.poinTersedia * 100)} · ${s.ditahanSaya} poin ditahan untuk pencairan'
                        : 'Setara ${rupiah(s.poinTersedia * 100)} · 1 poin = Rp100',
                    style: const TextStyle(
                      color: AppColors.hijauPucat,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: SizedBox(
                          height: 46,
                          child: FilledButton.icon(
                            onPressed: () => keTab(1),
                            style: FilledButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: AppColors.hijauTua,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                              textStyle: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            icon: const Icon(Icons.add, size: 18),
                            label: const Text('Setor Sampah'),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: SizedBox(
                          height: 46,
                          child: OutlinedButton(
                            onPressed: () => keTab(2),
                            style: OutlinedButton.styleFrom(
                              backgroundColor: AppColors.hijauGelap,
                              foregroundColor: Colors.white,
                              side: const BorderSide(color: Color(0xFF4E8F59)),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                              textStyle: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            child: const Text('Tukar Poin'),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Promo Kopdes
            Kartu(
              onTap: () => keTab(2),
              color: AppColors.kopdesBg,
              borderColor: AppColors.kopdesGaris,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.storefront_outlined,
                      color: Color(0xFF9A4A07),
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Belanja di Kopdes pakai poin',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF5C3305),
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Tukar poin jadi voucher belanja di Koperasi Desa Merah Putih desamu.',
                          style: TextStyle(
                            fontSize: 12,
                            height: 1.4,
                            color: AppColors.kopdes,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right, color: AppColors.kopdes),
                ],
              ),
            ),

            // Setoran aktif
            if (aktif != null) ...[
              const SizedBox(height: 14),
              _KartuSetoranAktif(setoran: aktif),
            ],
            const SizedBox(height: 20),

            // Kategori
            const Row(
              children: [
                Expanded(
                  child: Text(
                    'Kategori Sampah',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                ),
                Text(
                  'Nilai jual per kg',
                  style: TextStyle(fontSize: 12, color: AppColors.teksAbu),
                ),
              ],
            ),
            const SizedBox(height: 12),
            GridView(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                mainAxisExtent: 166,
              ),
              children: [
                for (final k in s.kategoriBernilai)
                  _KartuKategori(kategori: k, onTap: () => keTab(1)),
              ],
            ),
            const SizedBox(height: 10),
            for (final k in s.kategori.where((k) => k.residu))
              Kartu(
                onTap: () => keTab(1),
                borderColor: const Color(0xFFB8C2BA),
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    KategoriIkon(k),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            k.nama,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${k.contoh}. Tidak bisa didaur ulang, tetap bisa ikut dijemput.',
                            style: const TextStyle(
                              fontSize: 11,
                              height: 1.4,
                              color: AppColors.teksAbu,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Pill(
                      '0 poin',
                      bg: AppColors.abuBg,
                      fg: Color(0xFF4B5563),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 14),
            const KotakInfo(
              'Wajib dipilah. Sampah yang terpilah per kategori punya nilai jual ke pengepul, itulah sumber poinmu. Berat ditimbang petugas saat penjemputan.',
            ),
          ],
        ),
      ),
    );
  }
}

class _KartuKategori extends StatelessWidget {
  const _KartuKategori({required this.kategori, required this.onTap});

  final Kategori kategori;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Kartu(
      onTap: onTap,
      radius: 16,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          KategoriIkon(kategori),
          const SizedBox(height: 10),
          Text(
            kategori.nama,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 2),
          Expanded(
            child: Text(
              kategori.contoh,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11,
                height: 1.4,
                color: AppColors.teksAbu,
              ),
            ),
          ),
          Row(
            children: [
              Text(
                rupiah(kategori.hargaPerKg),
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.hijauTeks,
                ),
              ),
              const Text(
                '/kg',
                style: TextStyle(fontSize: 12, color: AppColors.teksAbu),
              ),
              const Spacer(),
              Text(
                '${kategori.poinPerKg} poin',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppColors.teksAbu,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _KartuSetoranAktif extends StatelessWidget {
  const _KartuSetoranAktif({required this.setoran});

  final Setoran setoran;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final petugas = s.petugasById(setoran.petugasId);
    final judul = setoran.items
        .map((i) => s.kat(i.kategoriId).namaPendek)
        .join(' + ');
    final kemasan = setoran.items.map((i) => i.kemasanLabel).join(' + ');
    final String ket;
    switch (setoran.status) {
      case StatusSetoran.dijemput:
        ket = '${petugas?.nama ?? 'Petugas'} dalam perjalanan ke titik jemput';
        break;
      case StatusSetoran.diajukan:
        ket = petugas == null
            ? 'Menunggu admin menugaskan petugas'
            : 'Dijemput ${hariRelatif(setoran.tanggal).toLowerCase()} · ${setoran.slot}';
        break;
      case StatusSetoran.selesai:
        ket = 'Selesai';
        break;
    }
    return Kartu(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => DetailSetoranPage(id: setoran.id)),
      ),
      borderColor: const Color(0xFFCFE0F7),
      child: Column(
        children: [
          Row(
            children: [
              const Expanded(child: LabelSeksi('Setoran aktif')),
              StatusChip(setoran.status),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF2FE),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.local_shipping_outlined,
                  color: AppColors.biruBar,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$judul · $kemasan',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      ket,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.teksAbu,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: AppColors.teksAbu),
            ],
          ),
          const SizedBox(height: 12),
          ProgressStatus(setoran.status),
        ],
      ),
    );
  }
}
