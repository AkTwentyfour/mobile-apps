import 'package:flutter/material.dart';

import '../../data/app_state.dart';
import '../../theme.dart';
import '../../utils.dart';
import '../../widgets/common.dart';
import 'tugas_selesai_page.dart';

import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';

/// Status DIJEMPUT: petugas tiba, cek pilahan, menimbang per kategori.
class ProsesJemputPage extends StatefulWidget {
  const ProsesJemputPage({super.key, required this.id});

  final String id;

  @override
  State<ProsesJemputPage> createState() => _ProsesJemputPageState();
}

class _ProsesJemputPageState extends State<ProsesJemputPage> {
  bool _tiba = false;
  bool _terpilah = false;
  bool _foto = false;
  bool _memuat = false;
  final List<TextEditingController> _berat = [];

  Uint8List? _fotoBytes;
  final _picker = ImagePicker();

  Future<void> _ambilFoto(ImageSource sumber) async {
    try {
      final hasil = await _picker.pickImage(
        source: sumber,
        imageQuality: 75,
        maxWidth: 1280,
      );
      if (hasil == null) return;
      final bytes = await hasil.readAsBytes();
      if (!mounted) return;
      setState(() {
        _fotoBytes = bytes;
        _foto = true;
      });
      toast(context, 'Foto timbangan berhasil diambil');
    } catch (e) {
      if (!mounted) return;
      toast(context, 'Gagal membuka kamera: $e', galat: true);
    }
  }

  void _pilihSumberFoto() {
    bukaLembar(
      context,
      judul: 'Foto Timbangan',
      isi: (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(
              Icons.photo_camera_outlined,
              color: AppColors.hijauTua,
            ),
            title: const Text('Ambil dari Kamera'),
            onTap: () {
              Navigator.pop(ctx);
              _ambilFoto(ImageSource.camera);
            },
          ),
          ListTile(
            leading: const Icon(
              Icons.photo_library_outlined,
              color: AppColors.hijauTua,
            ),
            title: const Text('Pilih dari Galeri'),
            subtitle: const Text('Cocok saat demo di laptop tanpa webcam'),
            onTap: () {
              Navigator.pop(ctx);
              _ambilFoto(ImageSource.gallery);
            },
          ),
        ],
      ),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_berat.isEmpty) {
      final x = AppScope.read(context).cariSetoran(widget.id);
      for (var i = 0; i < (x?.items.length ?? 0); i++) {
        _berat.add(TextEditingController(text: '0'));
      }
    }
  }

  @override
  void dispose() {
    for (final c in _berat) {
      c.dispose();
    }
    super.dispose();
  }

  double _nilai(int i) =>
      double.tryParse(_berat[i].text.replaceAll(',', '.').trim()) ?? 0;

  void _ubah(int i, double delta) {
    final baru = (_nilai(i) + delta).clamp(0, 999).toDouble();
    setState(() => _berat[i].text = kg(baru));
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final x = s.cariSetoran(widget.id);
    if (x != null) {
      while (_berat.length < x.items.length) {
        _berat.add(TextEditingController(text: '0'));
      }
    }
    if (x == null || _berat.length < x.items.length) {
      return Scaffold(
        appBar: AppBar(title: const Text('Sedang Dijemput')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    var total = 0.0;
    var totalBerat = 0.0;
    for (var i = 0; i < x.items.length; i++) {
      total += _nilai(i) * s.kat(x.items[i].kategoriId).hargaPerKg;
      totalBerat += _nilai(i);
    }
    final siap = _tiba && _terpilah && totalBerat > 0;

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 64,
        backgroundColor: AppColors.biru,
        foregroundColor: Colors.white,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Sedang Dijemput',
              style: TextStyle(
                color: Colors.white,
                fontSize: 17,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              '${x.id} · ${x.nasabah}',
              style: const TextStyle(fontSize: 12, color: Color(0xFFC7D6F5)),
            ),
          ],
        ),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 16),
            child: Pill('Dijemput', bg: AppColors.biruBg, fg: AppColors.biru),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
        children: [
          Kartu(
            color: const Color(0xFFEAF2FE),
            borderColor: const Color(0xFFCFE0F7),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: [
                const Icon(
                  Icons.location_on_outlined,
                  color: AppColors.biru,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    x.alamat,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => bukaMaps(
                    context,
                    lat: x.lat,
                    lng: x.lng,
                    alamat: x.alamat,
                  ),
                  child: const Text(
                    'Maps',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          KotakCentang(
            nilai: _tiba,
            onUbah: (v) => setState(() => _tiba = v),
            judul: 'Saya sudah tiba di lokasi',
            sub: 'Konfirmasi sebelum menimbang sampah',
          ),
          const SizedBox(height: 10),
          KotakCentang(
            nilai: _terpilah,
            onUbah: (v) => setState(() => _terpilah = v),
            judul: 'Sampah sudah terpilah sesuai kategori',
            sub: 'Bila tercampur, minta nasabah memilah dulu',
          ),
          if (_tiba && !_terpilah) ...[
            const SizedBox(height: 10),
            TombolKedua(
              label: 'Minta nasabah memilah dulu',
              icon: Icons.campaign_outlined,
              warna: AppColors.kuning,
              onPressed: () => toast(
                context,
                '${x.nasabah} diberi tahu untuk memilah sampah',
              ),
            ),
          ],
          const SizedBox(height: 14),
          Kartu(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const LabelSeksi(
                  'Timbang per kategori',
                  trailing: Text(
                    'kg',
                    style: TextStyle(fontSize: 11, color: AppColors.teksAbu),
                  ),
                ),
                const SizedBox(height: 12),
                for (var i = 0; i < x.items.length; i++) ...[
                  if (i > 0) const Divider(height: 24),
                  Row(
                    children: [
                      KategoriIkon(s.kat(x.items[i].kategoriId), size: 32),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${s.kat(x.items[i].kategoriId).namaPendek} · ${x.items[i].jenis}',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              s.kat(x.items[i].kategoriId).residu
                                  ? '${x.items[i].kemasanLabel} · 0 poin, tetap dicatat'
                                  : '${x.items[i].kemasanLabel} · ${rupiah(s.kat(x.items[i].kategoriId).hargaPerKg)}/kg',
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.teksAbu,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      _tombol(Icons.remove, () => _ubah(i, -0.1), false),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: _berat[i],
                          textAlign: TextAlign.center,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                          ),
                          decoration: const InputDecoration(
                            suffixText: 'kg',
                            fillColor: AppColors.latar,
                          ),
                          onChanged: (_) => setState(() {}),
                        ),
                      ),
                      const SizedBox(width: 10),
                      _tombol(Icons.add, () => _ubah(i, 0.1), true),
                    ],
                  ),
                  const SizedBox(height: 6),
                  BarisInfo(
                    'Nilai jual',
                    rupiah(_nilai(i) * s.kat(x.items[i].kategoriId).hargaPerKg),
                  ),
                ],
                const SizedBox(height: 12),
                if (_fotoBytes != null) ...[
                  Stack(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.memory(
                          _fotoBytes!,
                          width: double.infinity,
                          height: 180,
                          fit: BoxFit.cover,
                        ),
                      ),
                      Positioned(
                        top: 8,
                        right: 8,
                        child: Material(
                          color: Colors.black54,
                          shape: const CircleBorder(),
                          child: IconButton(
                            tooltip: 'Hapus foto',
                            icon: const Icon(
                              Icons.close,
                              color: Colors.white,
                              size: 18,
                            ),
                            onPressed: () => setState(() {
                              _fotoBytes = null;
                              _foto = false;
                            }),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                ],
                SizedBox(
                  width: double.infinity,
                  height: 44,
                  child: OutlinedButton.icon(
                    onPressed: _pilihSumberFoto,
                    icon: Icon(
                      _foto ? Icons.check : Icons.photo_camera_outlined,
                      size: 18,
                    ),
                    label: Text(
                      _foto
                          ? 'Foto timbangan tersimpan · ambil ulang'
                          : 'Foto timbangan (opsional)',
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: _foto
                          ? AppColors.hijauTua
                          : const Color(0xFF3C4B40),
                      backgroundColor: _foto
                          ? AppColors.hijauMuda
                          : const Color(0xFFF6F8F6),
                      side: BorderSide(
                        color: _foto
                            ? AppColors.hijau
                            : const Color(0xFFB8C7BB),
                        width: 1.5,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.hijauMuda,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              children: [
                BarisInfo('Total berat', '${kg(totalBerat)} kg'),
                BarisInfo('Total nilai jual', rupiah(total)),
                BarisInfo(
                  'Poin untuk nasabah',
                  '+${total ~/ 100} poin',
                  tebal: true,
                  warnaNilai: AppColors.hijauTua,
                ),
                const SizedBox(height: 4),
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    '1 poin = Rp100 nilai jual',
                    style: TextStyle(fontSize: 11, color: Color(0xFF3C5A42)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: AppColors.garis)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (!siap)
                const Padding(
                  padding: EdgeInsets.only(bottom: 8),
                  child: Text(
                    'Centang tiba & cek pilah, lalu isi berat aktual.',
                    style: TextStyle(fontSize: 11, color: AppColors.teksAbu),
                  ),
                ),
              TombolUtama(
                label: 'Selesaikan Penjemputan',
                icon: Icons.check,
                memuat: _memuat,
                onPressed: siap
                    ? () async {
                        setState(() => _memuat = true);
                        final poin = await jalankan(
                          context,
                          () => AppScope.read(context).selesaikan(x.id, [
                            for (var i = 0; i < x.items.length; i++) _nilai(i),
                          ], foto: _foto),
                        );
                        if (!mounted) return;
                        setState(() => _memuat = false);
                        if (poin == null) return;
                        Navigator.pushReplacement(
                          context,
                          MaterialPageRoute(
                            builder: (_) => TugasSelesaiPage(id: x.id),
                          ),
                        );
                      }
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tombol(IconData icon, VoidCallback onTap, bool utama) {
    return Material(
      color: utama ? AppColors.hijau : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: utama
            ? BorderSide.none
            : const BorderSide(color: AppColors.garisInput),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: SizedBox(
          width: 50,
          height: 50,
          child: Icon(icon, color: utama ? Colors.white : AppColors.teks),
        ),
      ),
    );
  }
}
