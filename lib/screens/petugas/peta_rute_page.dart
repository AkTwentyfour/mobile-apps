import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

import '../../data/app_state.dart';
import '../../data/models.dart';
import '../../theme.dart';
import '../../utils.dart';
import '../../widgets/common.dart';
import '../../services/lokasi.dart';
import '../../widgets/peta.dart';
import 'detail_tugas_page.dart';
import 'proses_jemput_page.dart';

/// Peta titik jemput dari GPS nasabah + posisi petugas (tanpa live tracking).
class PetaRutePage extends StatefulWidget {
  const PetaRutePage({super.key});

  @override
  State<PetaRutePage> createState() => _PetaRutePageState();
}

class _PetaRutePageState extends State<PetaRutePage> {
  int _pilih = 0;
  bool _gps = false;

  Future<void> _perbaruiGps() async {
    setState(() => _gps = true);
    await AppScope.read(context).perbaruiPosisi();
    if (!mounted) return;
    setState(() => _gps = false);
    if (AppScope.read(context).posisiSaya == null) {
      toast(context, 'Lokasi belum didapat. Izinkan akses lokasi di browser.', galat: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final me = s.petugasLogin;
    final semua = [
      ...s.tugasPetugas(me.id, StatusSetoran.dijemput),
      ...s.tugasPetugas(me.id, StatusSetoran.diajukan),
    ];
    // Urutkan dari yang terdekat bila GPS tersedia
    if (s.posisiSaya != null) {
      double jarak(Setoran x) => x.punyaTitik ? Lokasi.meter(s.posisiSaya!, LatLng(x.lat!, x.lng!)) : double.infinity;
      semua.sort((a, b) => jarak(a).compareTo(jarak(b)));
    }
    final titik = semua;
    final pilih = titik.isEmpty ? null : _pilih.clamp(0, titik.length - 1);
    final berTitik = [for (var i = 0; i < titik.length; i++) if (titik[i].punyaTitik) i];
    final idxPeta = pilih == null ? -1 : berTitik.indexOf(pilih);

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 64,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Peta Rute'),
            const SizedBox(height: 2),
            Text(
              s.posisiSaya == null ? 'Titik jemput · ${me.wilayah}' : 'Urut dari titik terdekat',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w400, color: AppColors.teksAbu),
            ),
          ],
        ),
        shape: const Border(bottom: BorderSide(color: AppColors.garis)),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
            child: PetaLokasi(
              tinggi: 280,
              zoom: 14,
              posisiSaya: s.posisiSaya,
              terpilih: idxPeta < 0 ? null : idxPeta,
              aksi: Material(
                color: Colors.white,
                elevation: 2,
                borderRadius: BorderRadius.circular(12),
                child: IconButton(
                  tooltip: 'Perbarui lokasi saya',
                  onPressed: _gps ? null : _perbaruiGps,
                  icon: _gps
                      ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.my_location, color: AppColors.hijauTeks),
                ),
              ),
              titik: [
                for (var i = 0; i < titik.length; i++)
                  if (titik[i].punyaTitik)
                    TitikPeta(
                      LatLng(titik[i].lat!, titik[i].lng!),
                      nomor: '${i + 1}',
                      warna: titik[i].status == StatusSetoran.dijemput ? AppColors.biruBar : AppColors.kuningBar,
                      onTap: () => setState(() => _pilih = i),
                    ),
              ],
            ),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 10, 20, 4),
            child: Row(
              children: [
                _Legenda(warna: AppColors.kuningBar, teks: 'Diajukan'),
                SizedBox(width: 14),
                _Legenda(warna: AppColors.biruBar, teks: 'Sedang dijemput'),
                SizedBox(width: 14),
                _Legenda(warna: AppColors.teks, teks: 'Posisi kamu', kotak: true),
              ],
            ),
          ),
          Expanded(
            child: titik.isEmpty
                ? const Center(child: Text('Tidak ada titik jemput aktif.', style: TextStyle(color: AppColors.teksAbu)))
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
                    itemCount: titik.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, i) {
                      final x = titik[i];
                      final on = pilih == i;
                      return Kartu(
                        onTap: () => setState(() => _pilih = i),
                        borderColor: on ? AppColors.hijau : AppColors.garis,
                        borderWidth: on ? 1.5 : 1,
                        padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 14,
                              backgroundColor: x.status == StatusSetoran.dijemput ? AppColors.biruBar : AppColors.kuningBar,
                              child: Text('${i + 1}', style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w800)),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(x.nasabah, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                                  Text('${hariRelatif(x.tanggal)} ${x.slot} · ${s.jarakKe(x)}', style: const TextStyle(fontSize: 11, color: AppColors.teksAbu)),
                                  Text(x.alamat, style: const TextStyle(fontSize: 11, color: AppColors.teksAbu)),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: 'Detail',
                              icon: const Icon(Icons.chevron_right),
                              onPressed: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => x.status == StatusSetoran.dijemput ? ProsesJemputPage(id: x.id) : DetailTugasPage(id: x.id),
                                ),
                              ),
                            ),
                            IconButton.filledTonal(
                              tooltip: 'Navigasi Google Maps',
                              onPressed: () => bukaMaps(context, lat: x.lat, lng: x.lng, alamat: x.alamat),
                              icon: const Icon(Icons.navigation_outlined, size: 18),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _Legenda extends StatelessWidget {
  const _Legenda({required this.warna, required this.teks, this.kotak = false});

  final Color warna;
  final String teks;
  final bool kotak;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: warna,
            shape: kotak ? BoxShape.rectangle : BoxShape.circle,
            borderRadius: kotak ? BorderRadius.circular(3) : null,
          ),
        ),
        const SizedBox(width: 5),
        Text(teks, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFF3C4B40))),
      ],
    );
  }
}
