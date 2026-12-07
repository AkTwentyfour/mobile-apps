import 'package:flutter/material.dart';

import '../../data/app_state.dart';
import '../../data/models.dart';
import '../../theme.dart';
import '../../utils.dart';
import '../../widgets/common.dart';
import 'detail_setoran_page.dart';

class RiwayatPage extends StatefulWidget {
  const RiwayatPage({super.key, this.baruId});

  final String? baruId; // setoran yang baru saja diajukan

  @override
  State<RiwayatPage> createState() => _RiwayatPageState();
}

class _RiwayatPageState extends State<RiwayatPage> {
  int _filter = 0;
  static const _label = ['Semua', 'Diajukan', 'Dijemput', 'Selesai'];

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final semua = s.setoranSaya;
    final list = _filter == 0
        ? semua
        : semua.where((x) => x.status == StatusSetoran.values[_filter - 1]).toList();

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 64,
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Riwayat & Status'),
            SizedBox(height: 2),
            Text('Pantau pergerakan penjemputan sampahmu', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w400, color: AppColors.teksAbu)),
          ],
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(56),
          child: Container(
            height: 56,
            decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.garis))),
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
              itemCount: _label.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, i) {
                final n = i == 0 ? semua.length : semua.where((x) => x.status == StatusSetoran.values[i - 1]).length;
                return ChoiceChip(
                  label: Text('${_label[i]} $n'),
                  selected: _filter == i,
                  onSelected: (_) => setState(() => _filter = i),
                  showCheckmark: false,
                  selectedColor: AppColors.hijauTua,
                  backgroundColor: Colors.white,
                  labelStyle: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: _filter == i ? Colors.white : const Color(0xFF3C4B40),
                  ),
                  shape: StadiumBorder(side: BorderSide(color: _filter == i ? AppColors.hijauTua : AppColors.garisInput)),
                );
              },
            ),
          ),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: () => s.muat(diam: true),
        child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        children: [
          if (widget.baruId != null) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(color: AppColors.hijauTua, borderRadius: BorderRadius.circular(14)),
              child: const Row(
                children: [
                  CircleAvatar(radius: 16, backgroundColor: AppColors.hijauSedang, child: Icon(Icons.check, size: 18, color: Colors.white)),
                  SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Pengajuan berhasil dikirim', style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w700)),
                        SizedBox(height: 2),
                        Text('Menunggu admin menugaskan petugas penjemput.', style: TextStyle(color: AppColors.hijauPucat, fontSize: 11)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
          if (list.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 48),
              child: Text('Belum ada setoran dengan status ini.', textAlign: TextAlign.center, style: TextStyle(color: AppColors.teksAbu)),
            ),
          for (final x in list)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: KartuRiwayat(setoran: x, baru: x.id == widget.baruId),
            ),
        ],
      ),
      ),
    );
  }
}

class KartuRiwayat extends StatelessWidget {
  const KartuRiwayat({super.key, required this.setoran, this.baru = false});

  final Setoran setoran;
  final bool baru;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final x = setoran;
    final kat = s.kat(x.items.first.kategoriId);
    final judul = x.items.length == 1
        ? kat.nama
        : x.items.map((i) => s.kat(i.kategoriId).namaPendek).join(' + ');
    final meta = x.status == StatusSetoran.selesai
        ? '${kg(x.totalBerat)} kg · ${rupiah(x.nilai)} · +${x.poin} poin'
        : x.items.map((i) => '${i.jenis} ${i.kemasanLabel}').join(' · ');
    final petugas = s.petugasById(x.petugasId);
    final String kaki;
    switch (x.status) {
      case StatusSetoran.diajukan:
        kaki = petugas == null
            ? 'Jadwal ${hariRelatif(x.tanggal)} · menunggu admin'
            : 'Jadwal ${hariRelatif(x.tanggal)} · ${x.slot}';
        break;
      case StatusSetoran.dijemput:
        kaki = 'Petugas: ${petugas?.nama ?? '-'}';
        break;
      case StatusSetoran.selesai:
        kaki = 'Selesai ${tglPendek(x.selesaiPada ?? x.tanggal)}';
        break;
    }

    return Kartu(
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => DetailSetoranPage(id: x.id))),
      borderColor: baru ? const Color(0xFFE8B44C) : AppColors.garis,
      borderWidth: baru ? 1.5 : 1,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              KategoriIkon(kat, size: 42),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(child: Text(judul, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700))),
                        if (baru) ...[
                          const SizedBox(width: 6),
                          const Pill('BARU', bg: Color(0xFFC2410C), fg: Colors.white),
                        ],
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(meta, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: AppColors.teksAbu)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              StatusChip(x.status),
            ],
          ),
          const SizedBox(height: 12),
          ProgressStatus(x.status),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(child: Text(kaki, style: const TextStyle(fontSize: 11, color: AppColors.teksAbu))),
              Text(x.id, style: const TextStyle(fontSize: 11, color: AppColors.teksAbu)),
            ],
          ),
        ],
      ),
    );
  }
}
