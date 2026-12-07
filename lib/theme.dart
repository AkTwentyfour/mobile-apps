import 'package:flutter/material.dart';

/// Warna & tema EcoBank (mengikuti desain di kanvas).
class AppColors {
  static const hijau = Color(0xFF2F7D3A);
  static const hijauTua = Color(0xFF1F5C2A);
  static const hijauGelap = Color(0xFF174A21);
  static const hijauSedang = Color(0xFF2E7A3A);
  static const hijauMuda = Color(0xFFE7F1E8);
  static const hijauTeks = Color(0xFF1F6B2C);
  static const hijauPucat = Color(0xFFCFE6D2);

  static const latar = Color(0xFFF3F6F3);
  static const teks = Color(0xFF14261A);
  static const teksAbu = Color(0xFF55665A);
  static const teksPudar = Color(0xFF6B7A6F);
  static const garis = Color(0xFFE1E9E2);
  static const garisInput = Color(0xFFD3DED5);

  static const kuningBg = Color(0xFFFEF3C7);
  static const kuning = Color(0xFF92400E);
  static const kuningBar = Color(0xFFB45309);
  static const biruBg = Color(0xFFDBEAFE);
  static const biru = Color(0xFF1E3A8A);
  static const biruBar = Color(0xFF1E40AF);
  static const hijauBg = Color(0xFFDCFCE7);
  static const hijauStatus = Color(0xFF166534);
  static const hijauBar = Color(0xFF15803D);
  static const merah = Color(0xFFB42318);
  static const merahBg = Color(0xFFFEE4E2);
  static const kopdesBg = Color(0xFFFFF7E0);
  static const kopdesGaris = Color(0xFFF1D98A);
  static const kopdes = Color(0xFF7A4A12);
  static const abuBg = Color(0xFFEEF0F2);
}

ThemeData buildTheme() {
  const radius12 = BorderRadius.all(Radius.circular(12));
  return ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.hijau,
      primary: AppColors.hijau,
      surface: Colors.white,
    ),
    scaffoldBackgroundColor: AppColors.latar,
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.white,
      foregroundColor: AppColors.teks,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.w700,
        color: AppColors.teks,
      ),
    ),
    inputDecorationTheme: const InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      isDense: true,
      contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: radius12,
        borderSide: BorderSide(color: AppColors.garisInput),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: radius12,
        borderSide: BorderSide(color: AppColors.garisInput),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: radius12,
        borderSide: BorderSide(color: AppColors.hijau, width: 1.5),
      ),
    ),
    navigationBarTheme: const NavigationBarThemeData(
      backgroundColor: Colors.white,
      indicatorColor: AppColors.hijauMuda,
      height: 68,
      surfaceTintColor: Colors.white,
    ),
    snackBarTheme: const SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.teks,
    ),
    dividerColor: AppColors.garis,
  );
}
