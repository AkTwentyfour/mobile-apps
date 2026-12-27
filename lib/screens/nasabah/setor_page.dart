import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

import '../../data/app_state.dart';
import '../../data/models.dart';
import '../../theme.dart';
import '../../utils.dart';
import '../../widgets/common.dart';
import '../../widgets/peta.dart';

/// Form Pengajuan Setor. Nasabah TIDAK mengisi berat: berat ditimbang petugas.
class SetorPage extends StatefulWidget {
  const SetorPage({super.key, required this.onTerkirim});

  final ValueChanged<String> onTerkirim;

  @override
  State<SetorPage> createState() => _SetorPageState();
}

class _SetorPageState extends State<SetorPage> {
  static const _lainnya = 'Lainnya…';
  static const _slot = [
    '08:00–10:00',
    '10:00–12:00',
    '13:00–15:00',
    '15:00–17:00',
  ];
  static const _slotPenuh = 3;

  final Set<String> _pilih = {'plastik', 'kertas'};
  final Map<String, String> _jenis = {};
  final Map<String, TextEditingController> _jenisLain = {};
  final Map<String, int> _jumlah = {};
  final _catatan = TextEditingController();
  final _alamat = TextEditingController();
  LatLng? _titik;
  bool _alamatSiap = false;
  bool _memuat = false;
  bool _sudahDipilah = false;
  int _hari = 0;
  int _jam = 1;

  @override
  void dispose() {
    for (final c in _jenisLain.values) {
      c.dispose();
    }
    _catatan.dispose();
    _alamat.dispose();
    super.dispose();
  }

  TextEditingController _ctrl(String id) =>
      _jenisLain.putIfAbsent(id, TextEditingController.new);

  List<DateTime> get _pilihanHari {
    final n = DateTime.now();
    return List.generate(4, (i) => DateTime(n.year, n.month, n.day + 1 + i));
  }

  bool get _valid {
    if (_pilih.isEmpty || !_sudahDipilah || _memuat) return false;
    for (final id in _pilih) {
      if (_jenis[id] == _lainnya && _ctrl(id).text.trim().isEmpty) return false;
    }
    return true;
  }

  Future<void> _ajukan() async {
    final s = AppScope.read(context);
    final items = <ItemSetoran>[
      for (final k in s.kategori)
        if (_pilih.contains(k.id))
          ItemSetoran(
            kategoriId: k.id,
            jenis: _jenis[k.id] == _lainnya
                ? 'Lainnya: ${_ctrl(k.id).text.trim()}'
                : (_jenis[k.id] ?? (k.jenis.isEmpty ? k.nama : k.jenis.first)),
            kemasan: _jumlah[k.id] ?? 1,
            satuan: k.satuan,
          ),
    ];
    setState(() => _memuat = true);
    final id = await jalankan(
      context,
      () => s.ajukanSetoran(
        items: items,
        tanggal: _pilihanHari[_hari],
        slot: _slot[_jam],
        catatan: _catatan.text.trim(),
        alamat: _alamat.text.trim(),
        titik: _titik ?? s.titikRumah,
      ),
    );
    if (!mounted) return;
    setState(() => _memuat = false);
    if (id != null) {
      toast(context, 'Pengajuan $id terkirim');
      widget.onTerkirim(id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    if (!_alamatSiap && s.saya != null) {
      _alamat.text = s.saya!.alamat;
      _alamatSiap = true;
    }
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 64,
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Form Pengajuan Setor'),
            SizedBox(height: 2),
            Text(
              'Berat ditimbang petugas saat penjemputan',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w400,
                color: AppColors.teksAbu,
              ),
            ),
          ],
        ),
        shape: const Border(bottom: BorderSide(color: AppColors.garis)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
        children: [
          // 1. Kategori
          const _Judul(
            '1. Kategori yang disetor *',
            sub: 'Boleh lebih dari satu, tiap kategori dikemas terpisah.',
          ),
          const SizedBox(height: 10),
          LayoutBuilder(
            builder: (context, constraints) {
              const jarak = 8.0;
              final lebar = (constraints.maxWidth - (jarak * 2)) / 3;
              return Wrap(
                spacing: jarak,
                runSpacing: jarak,
                children: [
                  for (final k in s.kategori)
                    SizedBox(width: lebar, child: _chipKategori(k)),
                ],
              );
            },
          ),
          const SizedBox(height: 20),

          // 2. Jenis & kemasan
          const _Judul('2. Jenis & jumlah kemasan *'),
          const SizedBox(height: 10),
          if (_pilih.isEmpty)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFC9D3CB)),
              ),
              child: const Text(
                'Pilih minimal satu kategori di atas.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: AppColors.teksAbu),
              ),
            ),
          for (final k in s.kategori)
            if (_pilih.contains(k.id))
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _kartuItem(k),
              ),
          KotakCentang(
            nilai: _sudahDipilah,
            onUbah: (v) => setState(() => _sudahDipilah = v),
            judul: 'Sampah sudah saya pilah per kategori, bersih & kering',
            sub: 'Sampah tercampur tidak punya nilai jual dan akan ditolak petugas.',
          ),
          const SizedBox(height: 20),

          // 3. Jadwal
          const _Judul('3. Jadwal Penjemputan *'),
          const SizedBox(height: 10),
          Row(
            children: [
              for (var i = 0; i < _pilihanHari.length; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                Expanded(child: _chipHari(i, _pilihanHari[i])),
              ],
            ],
          ),
          const SizedBox(height: 8),
          for (var baris = 0; baris < 2; baris++)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  Expanded(child: _chipJam(baris * 2)),
                  const SizedBox(width: 8),
                  Expanded(child: _chipJam(baris * 2 + 1)),
                ],
              ),
            ),
          const SizedBox(height: 12),

          // 4. Lokasi
          const _Judul(
            '4. Titik Jemput (GPS) *',
            sub: 'Pin awal = alamat rumahmu. Tekan tombol GPS untuk lokasi sekarang.',
          ),
          const SizedBox(height: 10),
          PilihLokasi(
            awal: s.titikRumah,
            onBerubah: (titik, _) => _titik = titik,
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _alamat,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'Alamat / patokan titik jemput',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _catatan,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'Catatan untuk petugas (opsional)',
            ),
          ),
        ],
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: AppColors.garis)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (!_valid)
                const Padding(
                  padding: EdgeInsets.only(bottom: 8),
                  child: Text(
                    'Pilih kategori, isi jenis, dan centang konfirmasi pilah dulu.',
                    style: TextStyle(fontSize: 11, color: AppColors.teksAbu),
                  ),
                ),
              TombolUtama(
                label: 'Ajukan Penjemputan',
                icon: Icons.check,
                memuat: _memuat,
                onPressed: _valid ? _ajukan : null,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _chipKategori(Kategori k) {
    final on = _pilih.contains(k.id);
    return Material(
      color: on ? AppColors.hijauMuda : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: on ? AppColors.hijau : AppColors.garisInput,
          width: on ? 1.5 : 1,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () =>
            setState(() => on ? _pilih.remove(k.id) : _pilih.add(k.id)),
        child: Container(
          constraints: const BoxConstraints(minHeight: 74),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                k.icon,
                size: 22,
                color: on ? AppColors.hijauTua : const Color(0xFF3C4B40),
              ),
              const SizedBox(height: 6),
              Text(
                k.namaPendek,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  height: 1.2,
                  fontWeight: FontWeight.w700,
                  color: on ? AppColors.hijauTua : const Color(0xFF3C4B40),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _kartuItem(Kategori k) {
    final daftarJenis = k.jenis.isEmpty ? [k.nama] : k.jenis;
    final jenis = _jenis[k.id] ?? daftarJenis.first;
    final jumlah = _jumlah[k.id] ?? 1;
    return Kartu(
      radius: 16,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              KategoriIkon(k, size: 32),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  k.nama,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                k.residu ? '0 poin' : '${rupiah(k.hargaPerKg)}/kg',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppColors.teksAbu,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Text(
            'Jenis sampah',
            style: TextStyle(fontSize: 11, color: AppColors.teksAbu),
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.garisInput),
            ),
            child: DropdownButton<String>(
              value: jenis,
              isExpanded: true,
              underline: const SizedBox.shrink(),
              borderRadius: BorderRadius.circular(12),
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.teks,
              ),
              items: [
                for (final j in [...daftarJenis, _lainnya])
                  DropdownMenuItem(value: j, child: Text(j)),
              ],
              onChanged: (v) =>
                  setState(() => _jenis[k.id] = v ?? daftarJenis.first),
            ),
          ),
          if (jenis == _lainnya) ...[
            const SizedBox(height: 10),
            TextField(
              controller: _ctrl(k.id),
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                labelText: 'Jenis lainnya *',
                hintText: _contohLain[k.id] ?? 'Tulis jenis sampah',
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Petugas akan mengecek di lokasi apakah jenis ini punya nilai jual di kategori ${k.nama}.',
              style: const TextStyle(
                fontSize: 11,
                height: 1.4,
                color: AppColors.teksAbu,
              ),
            ),
          ],
          if (k.residu) ...[
            const SizedBox(height: 10),
            const KotakInfo(
              'Tidak dapat poin karena tidak bisa didaur ulang. Tetap dijemput agar tidak dibuang sembarangan; kemas terpisah & tertutup.',
              bg: AppColors.abuBg,
              fg: Color(0xFF374151),
            ),
          ],
          const SizedBox(height: 10),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Jumlah kemasan',
                  style: TextStyle(fontSize: 12, color: AppColors.teksAbu),
                ),
              ),
              Stepper2(
                teks: '$jumlah ${k.satuan}',
                lebarTeks: 84,
                onKurang: jumlah > 1
                    ? () => setState(() => _jumlah[k.id] = jumlah - 1)
                    : null,
                onTambah: () => setState(() => _jumlah[k.id] = jumlah + 1),
              ),
            ],
          ),
        ],
      ),
    );
  }

  static const _contohLain = {
    'plastik': 'mis. Botol sabun / sampo',
    'kertas': 'mis. Karton telur',
    'logam': 'mis. Panci bekas',
    'kaca': 'mis. Botol kecap kaca',
    'dapur': 'mis. Ampas kopi',
  };

  Widget _chipHari(int i, DateTime d) {
    final on = _hari == i;
    return _Pilihan(
      aktif: on,
      onTap: () => setState(() => _hari = i),
      tinggi: 72,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            namaHari(d),
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
          ),
          Text(
            '${d.day}',
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
          ),
          Text(
            namaBulan(d),
            style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  Widget _chipJam(int i) {
    final penuh = i == _slotPenuh;
    return _Pilihan(
      aktif: _jam == i,
      nonaktif: penuh,
      onTap: penuh ? null : () => setState(() => _jam = i),
      tinggi: 44,
      child: Text(
        penuh ? '${_slot[i]} · Penuh' : _slot[i],
        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
      ),
    );
  }
}

class _Judul extends StatelessWidget {
  const _Judul(this.teks, {this.sub});

  final String teks;
  final String? sub;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          teks,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
        ),
        if (sub != null) ...[
          const SizedBox(height: 2),
          Text(
            sub!,
            style: const TextStyle(fontSize: 11, color: AppColors.teksAbu),
          ),
        ],
      ],
    );
  }
}

class _Pilihan extends StatelessWidget {
  const _Pilihan({
    required this.aktif,
    required this.onTap,
    required this.child,
    required this.tinggi,
    this.nonaktif = false,
  });

  final bool aktif;
  final bool nonaktif;
  final VoidCallback? onTap;
  final Widget child;
  final double tinggi;

  @override
  Widget build(BuildContext context) {
    final fg = nonaktif
        ? AppColors.teksPudar
        : (aktif ? AppColors.hijauTua : const Color(0xFF3C4B40));
    return Material(
      color: nonaktif
          ? AppColors.latar
          : (aktif ? AppColors.hijauMuda : Colors.white),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: aktif
              ? AppColors.hijau
              : (nonaktif ? const Color(0xFFC9D3CB) : AppColors.garisInput),
          width: aktif ? 1.5 : 1,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: SizedBox(
          height: tinggi,
          child: Center(
            child: DefaultTextStyle.merge(
              style: TextStyle(color: fg),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}
