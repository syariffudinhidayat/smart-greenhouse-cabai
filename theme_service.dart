// lib/Services/theme_service.dart
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Kelola tema aplikasi: mode (terang/gelap/ikut sistem) dan warna aksen.
/// Pakai ChangeNotifier bawaan Flutter (tidak perlu package state management
/// tambahan) + SharedPreferences supaya pilihan tersimpan di device meski
/// aplikasi ditutup.
///
/// Aplikasi saat ini tidak lagi punya halaman Pengaturan untuk mengganti
/// tema secara manual - tema mengikuti nilai tersimpan terakhir (atau
/// default) dan mode terang/gelap perangkat.
class ThemeService extends ChangeNotifier {
  ThemeService._internal();
  static final ThemeService instance = ThemeService._internal();

  static const _keyMode = 'theme_mode';
  static const _keyColor = 'theme_color';
  static const _keyBackground = 'theme_background';

  ThemeMode _mode = ThemeMode.system;
  Color _seedColor = Colors.green;
  Color _backgroundColor = const Color(0xFFFFFFFF);

  ThemeMode get mode => _mode;
  Color get seedColor => _seedColor;

  /// Warna latar untuk Scaffold halaman Dashboard. Cuma dipakai saat mode
  /// terang - saat dark mode aktif, halaman tetap pakai warna gelap standar
  /// Material supaya kontras teks tetap terjaga.
  Color get backgroundColor {
    final brightness = _mode == ThemeMode.system
        ? WidgetsBinding.instance.platformDispatcher.platformBrightness
        : (_mode == ThemeMode.dark ? Brightness.dark : Brightness.light);
    if (brightness == Brightness.dark) {
      return const Color(0xFF121212);
    }
    return _backgroundColor;
  }

  /// Panggil sekali di main() sebelum runApp(), supaya tema tersimpan
  /// langsung terpakai saat aplikasi dibuka (tidak "kedip" ke default dulu).
  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final modeIndex = prefs.getInt(_keyMode);
    if (modeIndex != null && modeIndex >= 0 && modeIndex < ThemeMode.values.length) {
      _mode = ThemeMode.values[modeIndex];
    }
    final colorValue = prefs.getInt(_keyColor);
    if (colorValue != null) {
      _seedColor = Color(colorValue);
    }
    final bgValue = prefs.getInt(_keyBackground);
    if (bgValue != null) {
      _backgroundColor = Color(bgValue);
    }
    notifyListeners();
  }
}