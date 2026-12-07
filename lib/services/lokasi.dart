import 'dart:convert';

import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

class LokasiGagal implements Exception {
  LokasiGagal(this.pesan);

  final String pesan;

  @override
  String toString() => pesan;
}

/// GPS perangkat (di Chrome memakai izin lokasi browser).
class Lokasi {
  /// Titik awal peta bila GPS belum tersedia (Surakarta).
  static const pusatDefault = LatLng(-7.5666, 110.8166);

  static Future<LatLng> ambil() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw LokasiGagal('Lokasi/GPS perangkat belum aktif');
    }
    var izin = await Geolocator.checkPermission();
    if (izin == LocationPermission.denied) {
      izin = await Geolocator.requestPermission();
    }
    if (izin == LocationPermission.denied) {
      throw LokasiGagal('Izin lokasi ditolak');
    }
    if (izin == LocationPermission.deniedForever) {
      throw LokasiGagal('Izin lokasi diblokir. Aktifkan lewat ikon gembok di address bar / pengaturan HP');
    }
    try {
      final p = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );
      return LatLng(p.latitude, p.longitude);
    } catch (_) {
      throw LokasiGagal('Gagal membaca lokasi. Coba lagi di tempat terbuka');
    }
  }

  /// Alamat dari koordinat (OpenStreetMap Nominatim). Null bila gagal.
  static Future<String?> alamatDari(LatLng t) async {
    try {
      final uri = Uri.parse(
        'https://nominatim.openstreetmap.org/reverse?format=jsonv2&accept-language=id&zoom=18'
        '&lat=${t.latitude}&lon=${t.longitude}',
      );
      final res = await http.get(uri, headers: {'Accept': 'application/json'}).timeout(const Duration(seconds: 8));
      if (res.statusCode != 200) return null;
      final j = jsonDecode(res.body) as Map<String, dynamic>;
      final a = j['address'];
      if (a is! Map) return j['display_name'] as String?;
      final bagian = <Object?>[
        a['road'],
        a['house_number'],
        a['neighbourhood'] ?? a['hamlet'],
        a['village'] ?? a['suburb'],
        a['city'] ?? a['town'] ?? a['county'],
      ].whereType<String>().where((x) => x.isNotEmpty).toList();
      return bagian.isEmpty ? j['display_name'] as String? : bagian.join(', ');
    } catch (_) {
      return null;
    }
  }

  static double meter(LatLng a, LatLng b) =>
      Geolocator.distanceBetween(a.latitude, a.longitude, b.latitude, b.longitude);

  static String teksJarak(double meter) => meter < 1000
      ? '${meter.round()} m'
      : '${(meter / 1000).toStringAsFixed(1).replaceAll('.', ',')} km';

  static String teksKoordinat(LatLng t) =>
      '${t.latitude.toStringAsFixed(5)}, ${t.longitude.toStringAsFixed(5)}';
}
