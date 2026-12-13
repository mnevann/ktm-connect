import 'package:flutter/material.dart';

/// Palet warna KTM (aturan 60-30-10).
class AppColors {
  AppColors._();

  /// 60% - background utama.
  static const white = Color(0xFFFFFFFF);

  /// 30% - header, splash, teks utama di atas putih.
  static const brown = Color(0xFF543822);

  /// 10% - aksen (garis, ikon aktif, tombol penting). Jangan untuk teks kecil di atas putih.
  static const gold = Color(0xFFAE9166);

  // Turunan untuk kebutuhan UI.
  static const brownDeep = Color(0xFF3E2817);
  static const brownSoft = Color(0xFF7A5A40);

  /// Emas yang lebih gelap, khusus teks chord di atas putih (kontras ~4,7:1).
  static const goldInk = Color(0xFF8A6B3C);
  static const goldLight = Color(0xFFE9DFD0);
  static const cream = Color(0xFFF8F4EE);
  static const line = Color(0xFFEDE5DA);
  static const textMuted = Color(0xFF7C6B5D);
}

class AppFonts {
  AppFonts._();
  static const serif = 'PlayfairDisplay';
  static const sans = 'PlusJakartaSans';
}
