import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

import '../../data/app_state.dart';
import '../../data/models.dart';
import '../../theme.dart';
import '../../utils.dart';
import '../../widgets/common.dart';
import '../../widgets/peta.dart';
import 'proses_jemput_page.dart';

class DetailTugasPage extends StatefulWidget {
  const DetailTugasPage({super.key, required this.id});

  final String id;

  @override
  State<DetailTugasPage> createState() => _DetailTugasPageState();
}

class _DetailTugasPageState extends State<DetailTugasPage> {
  bool _memuat = false;

  Future<void> _mulai(String id, bool belumJemput) async {
    if (belumJemput) {
      setState(() => _memuat = true);
      final ok = await jalankan(context, () async {
        await AppScope.read(context).mulaiJemput(id);
        return true;
      });
      if (!mounted) return;
      setState(() => _memuat = false);
      if (ok != true) return;
    }
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => ProsesJemputPage(id: id)));
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final x = s.cariSetoran(widget.id);
    if (x == null) {
      return Scaffold(appBar: AppBar(title: const Text('Detail Tugas')), body: const Center(child: CircularProgressIndicator()));
    }
    final belumJemput = x.status == StatusSetoran.diajukan;

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 64,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Detail Tugas'),
            const SizedBox(height: 2),
            Text(x.id, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w400, color: AppColors.teksAbu)),
          ],
        ),
        actions: [Padding(padding: const EdgeInsets.only(right: 16), child: StatusChip(x.status))],
        shape: const Border(bottom: BorderSide(color: AppColors.garis)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        children: [
          Kartu(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                Avatar(x.nasabah.split(' ').map((w) => w[0]).take(2).join(), bg: AppColors.hijauMuda, fg: AppColors.hijauTua),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(x.nasabah, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                      Text('Nasabah · ${x.telepon}', style: const TextStyle(fontSize: 12, color: AppColors.teksAbu)),
                    ],
                  ),
                ),
                IconButton.outlined(
                  tooltip: 'Hubungi via WhatsApp',
                  onPressed: () => bukaWhatsApp(context, x.telepon, 'Halo ${x.nasabah}, saya ${s.petugasLogin.nama} petugas EcoBank untuk setoran ${x.id}.'),
                  icon: const Icon(Icons.chat_outlined, color: AppColors.hijauTeks),
                  style: IconButton.styleFrom(side: const BorderSide(color: Color(0xFFDDE6DE))),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Kartu(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const LabelSeksi('Rincian sampah', trailing: Pill('Dipilah nasabah', bg: AppColors.hijauBg, fg: AppColors.hijauStatus)),
                const SizedBox(height: 12),
                for (final i in x.items) ...[
                  Row(
                    children: [
                      KategoriIkon(s.kat(i.kategoriId)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('${s.kat(i.kategoriId).namaPendek} · ${i.jenis}', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                            Text(
                              s.kat(i.kategoriId).residu
                                  ? '${i.kemasanLabel} · 0 poin (residu)'
                                  : '${i.kemasanLabel} · ${rupiah(s.kat(i.kategoriId).hargaPerKg)}/kg',
                              style: const TextStyle(fontSize: 12, color: AppColors.teksAbu),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                ],
                const Divider(height: 8),
                BarisInfo('Jadwal', '${tglPendek(x.tanggal)} · ${x.slot}', tebal: true),
                const BarisInfo('Berat', 'Ditimbang di lokasi'),
                if (x.catatan.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(color: const Color(0xFFF6F8F6), borderRadius: BorderRadius.circular(10)),
                    child: Text('Catatan nasabah: ${x.catatan}', style: const TextStyle(fontSize: 12, height: 1.5, color: Color(0xFF3C4B40))),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
          Kartu(
            padding: EdgeInsets.zero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PetaLokasi(
                  tinggi: 180,
                  posisiSaya: s.posisiSaya,
                  titik: [if (x.punyaTitik) TitikPeta(LatLng(x.lat!, x.lng!))],
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.location_on_outlined, color: AppColors.hijauTeks, size: 20),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(x.alamat, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                                Text(
                                  x.punyaTitik ? 'Titik GPS nasabah · jarak ${s.jarakKe(x)}' : 'Nasabah belum menandai titik GPS',
                                  style: const TextStyle(fontSize: 12, color: AppColors.teksAbu),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TombolKedua(
                        label: 'Buka di Google Maps',
                        icon: Icons.navigation_outlined,
                        warna: AppColors.hijau,
                        onPressed: () => bukaMaps(context, lat: x.lat, lng: x.lng, alamat: x.alamat),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
        decoration: const BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: AppColors.garis))),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (belumJemput)
                const Padding(
                  padding: EdgeInsets.only(bottom: 8),
                  child: Text.rich(
                    TextSpan(
                      style: TextStyle(fontSize: 11, color: AppColors.teksAbu),
                      children: [
                        TextSpan(text: 'Status akan berubah menjadi '),
                        TextSpan(text: 'Dijemput', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.biru)),
                        TextSpan(text: ' dan nasabah mendapat notifikasi.'),
                      ],
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              TombolUtama(
                label: belumJemput ? 'Ambil Tugas / Mulai Jemput' : 'Lanjutkan Penjemputan',
                icon: Icons.local_shipping_outlined,
                memuat: _memuat,
                onPressed: () => _mulai(x.id, belumJemput),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
