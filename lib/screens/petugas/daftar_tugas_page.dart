import 'package:flutter/material.dart';

import '../../data/app_state.dart';
import '../../data/models.dart';
import '../../theme.dart';
import '../../utils.dart';
import '../../widgets/common.dart';
import 'detail_tugas_page.dart';
import 'proses_jemput_page.dart';
import 'tugas_selesai_page.dart';

class DaftarTugasPage extends StatefulWidget {
  const DaftarTugasPage({super.key, required this.keProfil});

  final VoidCallback keProfil;

  @override
  State<DaftarTugasPage> createState() => _DaftarTugasPageState();
}

class _DaftarTugasPageState extends State<DaftarTugasPage> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final me = s.petugasLogin;
    final tugas = s.tugasPetugas(me.id, StatusSetoran.diajukan);
    final jemput = s.tugasPetugas(me.id, StatusSetoran.dijemput);
    final selesai = s.tugasPetugas(me.id, StatusSetoran.selesai).reversed.toList();
    final list = [tugas, jemput, selesai][_tab];
    const judul = ['Tugas dari admin, urut jadwal terdekat', 'Sedang kamu jemput', 'Sudah selesai ditimbang'];

    return Column(
      children: [
        HeaderHijau(
          inisial: me.inisial,
          judul: 'Halo, ${me.nama}',
          sub: 'Petugas · Wilayah ${me.wilayah}',
          onAvatar: widget.keProfil,
          trailing: const Pill('● Bertugas', bg: AppColors.hijauSedang, fg: Colors.white),
          bawah: Row(
            children: [
              Expanded(child: StatKotak(nilai: '${tugas.length}', label: 'Tugas saya')),
              const SizedBox(width: 8),
              Expanded(child: StatKotak(nilai: '${jemput.length}', label: 'Sedang dijemput')),
              const SizedBox(width: 8),
              Expanded(child: StatKotak(nilai: '${selesai.where((x) => hariRelatif(x.selesaiPada ?? x.tanggal) == 'Hari ini').length}', label: 'Selesai hari ini')),
            ],
          ),
        ),
        Container(
          color: Colors.white,
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
          child: TabSegmen(
            label: ['Tugas Saya (${tugas.length})', 'Dijemput (${jemput.length})', 'Selesai (${selesai.length})'],
            aktif: _tab,
            onPilih: (i) => setState(() => _tab = i),
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () async {
              await s.perbaruiPosisi();
              await s.muat(diam: true);
            },
            child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
            children: [
              Text(judul[_tab], style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
              const SizedBox(height: 10),
              if (list.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 40),
                  child: Text('Belum ada tugas di sini.', textAlign: TextAlign.center, style: TextStyle(color: AppColors.teksAbu)),
                ),
              for (final x in list)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: KartuTugas(setoran: x),
                ),
            ],
          ),
          ),
        ),
      ],
    );
  }
}

class KartuTugas extends StatelessWidget {
  const KartuTugas({super.key, required this.setoran});

  final Setoran setoran;

  void _buka(BuildContext context) {
    final Widget page;
    switch (setoran.status) {
      case StatusSetoran.diajukan:
        page = DetailTugasPage(id: setoran.id);
        break;
      case StatusSetoran.dijemput:
        page = ProsesJemputPage(id: setoran.id);
        break;
      case StatusSetoran.selesai:
        page = TugasSelesaiPage(id: setoran.id);
        break;
    }
    Navigator.push(context, MaterialPageRoute(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final x = setoran;
    final isi = x.status == StatusSetoran.selesai
        ? '${x.items.map((i) => s.kat(i.kategoriId).namaPendek).join(' + ')} · ${kg(x.totalBerat)} kg · +${x.poin} poin'
        : x.items.map((i) => '${s.kat(i.kategoriId).namaPendek} ${i.kemasanLabel}').join(' + ');
    return Kartu(
      onTap: () => _buka(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              KategoriIkon(s.kat(x.items.first.kategoriId), size: 42),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(x.nasabah, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 2),
                    Text(isi, style: const TextStyle(fontSize: 12, color: AppColors.teksAbu)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              StatusChip(x.status),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(Icons.schedule, size: 15, color: AppColors.teksAbu),
              const SizedBox(width: 6),
              Text(
                x.status == StatusSetoran.selesai
                    ? 'Selesai ${waktuRelatif(x.selesaiPada ?? x.tanggal)}'
                    : '${hariRelatif(x.tanggal)} · ${x.slot}',
                style: const TextStyle(fontSize: 12, color: Color(0xFF3C4B40)),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              const Icon(Icons.location_on_outlined, size: 15, color: AppColors.teksAbu),
              const SizedBox(width: 6),
              Expanded(child: Text(x.alamat, style: const TextStyle(fontSize: 12, color: Color(0xFF3C4B40)))),
              Text(s.jarakKe(x), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
            ],
          ),
        ],
      ),
    );
  }
}
