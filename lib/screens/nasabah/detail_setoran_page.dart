import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

import '../../data/app_state.dart';
import '../../data/models.dart';
import '../../theme.dart';
import '../../utils.dart';
import '../../widgets/common.dart';
import '../../widgets/peta.dart';

class DetailSetoranPage extends StatelessWidget {
  const DetailSetoranPage({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final x = s.cariSetoran(id);
    if (x == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Detail Setoran')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    final petugas = s.petugasById(x.petugasId);

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 64,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Detail Setoran'),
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const LabelSeksi('Status penjemputan'),
                const SizedBox(height: 14),
                _Langkah(
                  selesai: true,
                  warna: const Color(0xFFFFDE37),
                  warnaIkon: AppColors.teks,
                  judul: 'Diajukan',
                  ket: '${tglJam(x.dibuat)} — kamu mengirim pengajuan',
                  garis: x.status.index >= 1 ? AppColors.biruBar : const Color(0xFFDDE6DE),
                ),
                _Langkah(
                  selesai: x.status.index >= 1,
                  aktif: x.status == StatusSetoran.dijemput,
                  warna: AppColors.biruBar,
                  judul: 'Dijemput',
                  ket: x.dijemputPada != null
                      ? '${tglJam(x.dijemputPada!)} — petugas mengambil tugas & menuju titik jemput'
                      : (petugas == null
                          ? 'Menunggu admin menugaskan petugas'
                          : 'Dijadwalkan ${tglPendek(x.tanggal)} · ${x.slot} oleh ${petugas.nama}'),
                  garis: x.status.index >= 2 ? AppColors.hijauBar : const Color(0xFFDDE6DE),
                ),
                _Langkah(
                  selesai: x.status == StatusSetoran.selesai,
                  warna: AppColors.hijauBar,
                  judul: 'Selesai',
                  ket: x.selesaiPada != null
                      ? '${tglJam(x.selesaiPada!)} — ditimbang, +${x.poin} poin masuk'
                      : 'Petugas menimbang tiap kategori & poin masuk ke akunmu',
                  terakhir: true,
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Kartu(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                PetaLokasi(
                  tinggi: 150,
                  titik: [if (x.punyaTitik) TitikPeta(LatLng(x.lat!, x.lng!))],
                  label: 'Titik jemput · ${x.alamat}',
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                  child: petugas == null
                      ? const Row(
                          children: [
                            Icon(Icons.hourglass_top, color: AppColors.kuning),
                            SizedBox(width: 10),
                            Expanded(child: Text('Petugas belum ditugaskan. Admin akan membagi tugas sesuai wilayah.', style: TextStyle(fontSize: 12, color: AppColors.teksAbu))),
                          ],
                        )
                      : Row(
                          children: [
                            Avatar(petugas.inisial, bg: AppColors.biruBg, fg: AppColors.biru),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(petugas.nama, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                                  const Text('Petugas penjemputan', style: TextStyle(fontSize: 12, color: AppColors.teksAbu)),
                                ],
                              ),
                            ),
                            OutlinedButton.icon(
                              onPressed: () => bukaWhatsApp(context, petugas.noHp, 'Halo ${petugas.nama}, saya ${s.namaNasabah} terkait setoran ${x.id}.'),
                              icon: const Icon(Icons.chat_outlined, size: 18),
                              label: const Text('WhatsApp'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.hijauTeks,
                                side: const BorderSide(color: Color(0xFFDDE6DE)),
                                minimumSize: const Size(0, 44),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                              ),
                            ),
                          ],
                        ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Kartu(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const LabelSeksi('Rincian setoran'),
                const SizedBox(height: 10),
                for (final i in x.items) ...[
                  Row(
                    children: [
                      KategoriIkon(s.kat(i.kategoriId), size: 34),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(s.kat(i.kategoriId).nama, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                            Text('${i.jenis} · ${i.kemasanLabel}', style: const TextStyle(fontSize: 12, color: AppColors.teksAbu)),
                          ],
                        ),
                      ),
                      Text(
                        i.beratKg == null ? 'belum ditimbang' : '${kg(i.beratKg!)} kg',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: i.beratKg == null ? AppColors.teksAbu : AppColors.teks),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                ],
                const Divider(height: 12),
                BarisInfo('Jadwal', '${tglPendek(x.tanggal)} · ${x.slot}'),
                BarisInfo('Titik jemput', x.alamat),
                if (x.catatan.isNotEmpty) BarisInfo('Catatan', x.catatan),
                const Divider(height: 20),
                if (x.status == StatusSetoran.selesai) ...[
                  BarisInfo('Nilai jual', rupiah(x.nilai)),
                  BarisInfo('Poin didapat', '+${x.poin} poin', tebal: true, warnaNilai: AppColors.hijauTeks),
                ] else
                  const Row(
                    children: [
                      Expanded(child: Text('Berat & poin', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600))),
                      Pill('Menunggu ditimbang petugas', bg: Color(0xFFEAF2FE), fg: AppColors.biru),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Langkah extends StatelessWidget {
  const _Langkah({
    required this.selesai,
    required this.warna,
    required this.judul,
    required this.ket,
    this.aktif = false,
    this.terakhir = false,
    this.garis = const Color(0xFFDDE6DE),
    this.warnaIkon = Colors.white,
  });

  final bool selesai;
  final bool aktif;
  final bool terakhir;
  final Color warna;
  final Color warnaIkon;
  final Color garis;
  final String judul;
  final String ket;

  @override
  Widget build(BuildContext context) {
    Widget bulat;
    if (aktif) {
      bulat = Container(
        width: 26,
        height: 26,
        decoration: BoxDecoration(
          color: warna,
          shape: BoxShape.circle,
          boxShadow: const [BoxShadow(color: AppColors.biruBg, spreadRadius: 5)],
        ),
        child: Center(child: Container(width: 8, height: 8, decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle))),
      );
    } else if (selesai) {
      bulat = Container(
        width: 26,
        height: 26,
        decoration: BoxDecoration(color: warna, shape: BoxShape.circle),
        child: Icon(Icons.check, size: 15, color: warnaIkon),
      );
    } else {
      bulat = Container(
        width: 26,
        height: 26,
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          border: Border.all(color: const Color(0xFFC9D3CB), width: 2),
        ),
      );
    }
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Column(
            children: [
              bulat,
              if (!terakhir) Expanded(child: Container(width: 2, color: garis)),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: terakhir ? 0 : 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    judul,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: selesai || aktif ? (aktif ? AppColors.biru : AppColors.teks) : AppColors.teksPudar,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(ket, style: const TextStyle(fontSize: 12, color: AppColors.teksAbu)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
