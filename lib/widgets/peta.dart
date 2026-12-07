import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../services/lokasi.dart';
import '../theme.dart';
import 'common.dart';

/// Lapisan peta OpenStreetMap (gratis, tanpa API key).
TileLayer petaDasar() => TileLayer(
      urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
      userAgentPackageName: 'com.ecobank.mobile_apps',
    );

Widget _atribusi() => SimpleAttributionWidget(source: const Text('OpenStreetMap contributors'));

class TitikPeta {
  const TitikPeta(this.posisi, {this.warna = AppColors.hijauTua, this.nomor, this.onTap});

  final LatLng posisi;
  final Color warna;
  final String? nomor;
  final VoidCallback? onTap;
}

/// Pin berbentuk lingkaran + tangkai.
class PinWidget extends StatelessWidget {
  const PinWidget({super.key, required this.warna, this.nomor, this.besar = false});

  final Color warna;
  final String? nomor;
  final bool besar;

  @override
  Widget build(BuildContext context) {
    final d = besar ? 40.0 : 34.0;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: d,
          height: d,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: warna,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 3),
            boxShadow: const [BoxShadow(color: Color(0x40000000), blurRadius: 6, offset: Offset(0, 2))],
          ),
          child: nomor == null
              ? const Icon(Icons.home_rounded, size: 16, color: Colors.white)
              : Text(nomor!, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13)),
        ),
        Container(width: 3, height: 10, color: warna),
      ],
    );
  }
}

/// Peta untuk MENAMPILKAN titik (detail setoran, detail tugas, peta rute).
class PetaLokasi extends StatefulWidget {
  const PetaLokasi({
    super.key,
    this.titik = const [],
    this.posisiSaya,
    this.tinggi = 160,
    this.zoom = 15,
    this.terpilih,
    this.aksi,
    this.label,
  });

  final List<TitikPeta> titik;
  final LatLng? posisiSaya;
  final double tinggi;
  final double zoom;
  final int? terpilih;
  final Widget? aksi;
  final String? label;

  @override
  State<PetaLokasi> createState() => _PetaLokasiState();
}

class _PetaLokasiState extends State<PetaLokasi> {
  final _peta = MapController();

  LatLng get _pusat {
    final t = widget.terpilih;
    if (t != null && t >= 0 && t < widget.titik.length) return widget.titik[t].posisi;
    if (widget.titik.isNotEmpty) return widget.titik.first.posisi;
    return widget.posisiSaya ?? Lokasi.pusatDefault;
  }

  @override
  void didUpdateWidget(covariant PetaLokasi lama) {
    super.didUpdateWidget(lama);
    if (lama.terpilih != widget.terpilih && widget.terpilih != null) {
      try {
        _peta.move(_pusat, _peta.camera.zoom);
      } catch (_) {}
    }
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(
        height: widget.tinggi,
        child: Stack(
          children: [
            FlutterMap(
              mapController: _peta,
              options: MapOptions(
                initialCenter: _pusat,
                initialZoom: widget.zoom,
                interactionOptions: const InteractionOptions(
                  flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                ),
              ),
              children: [
                petaDasar(),
                MarkerLayer(
                  markers: [
                    if (widget.posisiSaya != null)
                      Marker(
                        point: widget.posisiSaya!,
                        width: 24,
                        height: 24,
                        child: Container(
                          decoration: BoxDecoration(
                            color: AppColors.teks,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: Colors.white, width: 3),
                          ),
                        ),
                      ),
                    for (var i = 0; i < widget.titik.length; i++)
                      Marker(
                        point: widget.titik[i].posisi,
                        width: 44,
                        height: 54,
                        alignment: Alignment.topCenter,
                        child: GestureDetector(
                          onTap: widget.titik[i].onTap,
                          child: PinWidget(
                            warna: widget.titik[i].warna,
                            nomor: widget.titik[i].nomor,
                            besar: widget.terpilih == i,
                          ),
                        ),
                      ),
                  ],
                ),
                _atribusi(),
              ],
            ),
            if (widget.aksi != null) Positioned(right: 10, top: 10, child: widget.aksi!),
            if (widget.label != null)
              Positioned(
                left: 10,
                right: 10,
                bottom: 28,
                child: _LabelAlamat(widget.label!),
              ),
          ],
        ),
      ),
    );
  }
}

/// Peta untuk MEMILIH titik jemput: geser peta, pin tetap di tengah.
/// Tombol GPS mengambil lokasi perangkat. Alamat dicari otomatis.
class PilihLokasi extends StatefulWidget {
  const PilihLokasi({
    super.key,
    this.awal,
    required this.onBerubah,
    this.tinggi = 200,
    this.gpsOtomatis = false,
  });

  final LatLng? awal;
  final void Function(LatLng titik, String? alamat) onBerubah;
  final double tinggi;
  final bool gpsOtomatis; // ambil GPS saat pertama dibuka

  @override
  State<PilihLokasi> createState() => _PilihLokasiState();
}

class _PilihLokasiState extends State<PilihLokasi> {
  final _peta = MapController();
  late LatLng _titik = widget.awal ?? Lokasi.pusatDefault;
  String? _alamat;
  bool _mencariGps = false;
  bool _mencariAlamat = false;
  Timer? _jeda;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (widget.gpsOtomatis || widget.awal == null) {
        _pakaiGps(diam: true);
      } else {
        _cariAlamat(_titik);
      }
    });
  }

  @override
  void dispose() {
    _jeda?.cancel();
    super.dispose();
  }

  Future<void> _pakaiGps({bool diam = false}) async {
    setState(() => _mencariGps = true);
    try {
      final p = await Lokasi.ambil();
      if (!mounted) return;
      try {
        _peta.move(p, 17);
      } catch (_) {}
      _ubah(p, segera: true);
      if (!diam) toast(context, 'Lokasi diperbarui dari GPS');
    } on LokasiGagal catch (e) {
      if (mounted) toast(context, e.pesan, galat: true);
      widget.onBerubah(_titik, _alamat);
    } finally {
      if (mounted) setState(() => _mencariGps = false);
    }
  }

  void _ubah(LatLng p, {bool segera = false}) {
    _titik = p;
    widget.onBerubah(p, null);
    _jeda?.cancel();
    _jeda = Timer(Duration(milliseconds: segera ? 0 : 700), () => _cariAlamat(p));
    setState(() {});
  }

  Future<void> _cariAlamat(LatLng p) async {
    setState(() => _mencariAlamat = true);
    final a = await Lokasi.alamatDari(p);
    if (!mounted || p != _titik) return;
    setState(() {
      _alamat = a;
      _mencariAlamat = false;
    });
    widget.onBerubah(p, a);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: SizedBox(
            height: widget.tinggi,
            child: Stack(
              children: [
                FlutterMap(
                  mapController: _peta,
                  options: MapOptions(
                    initialCenter: _titik,
                    initialZoom: 17,
                    interactionOptions: const InteractionOptions(
                      flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                    ),
                    onPositionChanged: (camera, hasGesture) {
                      if (hasGesture) _ubah(camera.center);
                    },
                    onTap: (_, titik) {
                      try {
                        _peta.move(titik, _peta.camera.zoom);
                      } catch (_) {}
                      _ubah(titik);
                    },
                  ),
                  children: [petaDasar(), _atribusi()],
                ),
                // Pin tetap di tengah peta
                const IgnorePointer(
                  child: Center(
                    child: Padding(
                      padding: EdgeInsets.only(bottom: 52),
                      child: PinWidget(warna: AppColors.hijauTua),
                    ),
                  ),
                ),
                Positioned(
                  right: 10,
                  top: 10,
                  child: Material(
                    color: Colors.white,
                    elevation: 2,
                    borderRadius: BorderRadius.circular(12),
                    child: IconButton(
                      tooltip: 'Gunakan lokasi saya',
                      onPressed: _mencariGps ? null : () => _pakaiGps(),
                      icon: _mencariGps
                          ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                          : const Icon(Icons.my_location, color: AppColors.hijauTeks),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.garisInput),
          ),
          child: Row(
            children: [
              const Icon(Icons.location_on_outlined, size: 18, color: AppColors.hijauTeks),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _mencariAlamat ? 'Mencari alamat…' : (_alamat ?? 'Alamat tidak ditemukan, isi manual di bawah'),
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                    Text(Lokasi.teksKoordinat(_titik), style: const TextStyle(fontSize: 11, color: AppColors.teksAbu)),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        const Text('Geser peta atau ketuk untuk memindahkan pin titik jemput.', style: TextStyle(fontSize: 11, color: AppColors.teksAbu)),
      ],
    );
  }
}

class _LabelAlamat extends StatelessWidget {
  const _LabelAlamat(this.teks);

  final String teks;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        boxShadow: const [BoxShadow(color: Color(0x22000000), blurRadius: 6)],
      ),
      child: Row(
        children: [
          const Icon(Icons.location_on_outlined, size: 16, color: AppColors.hijauTeks),
          const SizedBox(width: 6),
          Expanded(
            child: Text(teks, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }
}
