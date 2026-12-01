import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Kelola bahasa aplikasi. ChangeNotifier supaya SEMUA halaman (termasuk
/// Dashboard) langsung ikut berubah begitu bahasa diganti.
class LanguageService extends ChangeNotifier {
  LanguageService._internal();
  static final LanguageService instance = LanguageService._internal();

  static const _keyLang = 'app_is_indonesia';

  bool _isIndonesia = true;

  // --- Kompatibilitas dengan kode lama yang pakai LanguageService.isIndonesia
  // sebagai field statis (login_page.dart, register_page.dart) ---
  static bool get isIndonesia => instance._isIndonesia;
  static set isIndonesia(bool value) => instance.setIndonesia(value);

  static String get lang => instance._isIndonesia ? 'id' : 'en';

  Future<void> setIndonesia(bool value) async {
    _isIndonesia = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyLang, value);
  }

  /// Panggil sekali di main() sebelum runApp(), supaya bahasa tersimpan
  /// langsung terpakai (tidak balik ke default Indonesia dulu tiap buka app).
  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getBool(_keyLang);
    if (saved != null) _isIndonesia = saved;
    notifyListeners();
  }

  static Map<String, Map<String, String>> text = {
    'id': {
      // Login & Register
      'login': 'MASUK',
      'email': 'Email',
      'password': 'Kata Sandi',
      'login_error': 'Email atau Password Salah',
      'register': 'DAFTAR',
      'register_title': 'Buat Akun Baru',
      'confirm_password': 'Konfirmasi Kata Sandi',
      'no_account_yet': 'Belum punya akun? Daftar',
      'already_have_account': 'Sudah punya akun? Masuk',
      'forgot_password': 'Lupa kata sandi?',
      'reset_password_title': 'Reset Kata Sandi',
      'reset_password_hint': 'Masukkan email akun kamu, link reset kata sandi akan dikirim ke email tsb.',
      'reset_password_send': 'Kirim Link Reset',
      'reset_password_sent': 'Link reset kata sandi sudah dikirim, cek email kamu.',
      'cancel': 'Batal',
      'password_mismatch': 'Konfirmasi kata sandi tidak cocok',
      'register_error': 'Gagal mendaftar. Periksa kembali data kamu.',

      // Dashboard
      'logout': 'Keluar',
      'dashboard_title': 'Monitoring Tanaman Cabai',
      'dashboard_tagline': 'Smart Watering · Fuzzy Logic',
      'label_suhu': 'Suhu',
      'label_kelembaban_tanah': 'Kelembapan Tanah',
      'label_kelembaban_udara': 'Kelembapan Udara',
      'label_tinggi_air_tandon': 'Ketinggian Air Tandon',
      'label_tinggi_tanaman': 'Tinggi Tanaman',
      'status_fuzzy_logic': 'Status Fuzzy Logic',
      'label_tanah': 'Tanah',
      'label_udara': 'Udara',
      'online': 'ONLINE',
      'offline': 'OFFLINE',
      'error_load_data': 'Gagal memuat data dari Firebase',

      // Kategori Fuzzy (label tampilan, bukan nilai internal)
      'kategori_kering': 'Kering',
      'kategori_lembab': 'Lembap',
      'kategori_basah': 'Basah',
      'kategori_dingin': 'Dingin',
      'kategori_optimal': 'Optimal',
      'kategori_panas': 'Panas',
      'kategori_rendah': 'Rendah',
      'kategori_sedang': 'Sedang',
      'kategori_tinggi': 'Tinggi',
    },

    'en': {
      // Login & Register
      'login': 'LOGIN',
      'email': 'Email',
      'password': 'Password',
      'login_error': 'Invalid Email or Password',
      'register': 'REGISTER',
      'register_title': 'Create New Account',
      'confirm_password': 'Confirm Password',
      'no_account_yet': "Don't have an account? Register",
      'already_have_account': 'Already have an account? Login',
      'forgot_password': 'Forgot password?',
      'reset_password_title': 'Reset Password',
      'reset_password_hint': 'Enter your account email, a reset link will be sent there.',
      'reset_password_send': 'Send Reset Link',
      'reset_password_sent': 'Password reset link sent, check your email.',
      'cancel': 'Cancel',
      'password_mismatch': 'Password confirmation does not match',
      'register_error': 'Registration failed. Please check your details.',

      // Dashboard
      'logout': 'Logout',
      'dashboard_title': 'Chili Plant Monitoring',
      'dashboard_tagline': 'Smart Watering · Fuzzy Logic',
      'label_suhu': 'Temperature',
      'label_kelembaban_tanah': 'Soil Moisture',
      'label_kelembaban_udara': 'Air Humidity',
      'label_tinggi_air_tandon': 'Tank Water Level',
      'label_tinggi_tanaman': 'Plant Height',
      'status_fuzzy_logic': 'Fuzzy Logic Status',
      'label_tanah': 'Soil',
      'label_udara': 'Air',
      'online': 'ONLINE',
      'offline': 'OFFLINE',
      'error_load_data': 'Failed to load data from Firebase',

      // Kategori Fuzzy (label tampilan, bukan nilai internal)
      'kategori_kering': 'Dry',
      'kategori_lembab': 'Moist',
      'kategori_basah': 'Wet',
      'kategori_dingin': 'Cold',
      'kategori_optimal': 'Optimal',
      'kategori_panas': 'Hot',
      'kategori_rendah': 'Low',
      'kategori_sedang': 'Medium',
      'kategori_tinggi': 'High',
    },
  };

  static String t(String key) {
    return text[lang]?[key] ?? key;
  }
}