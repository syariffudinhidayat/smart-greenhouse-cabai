import 'package:firebase_database/firebase_database.dart';

/// Path RTDB bersifat flat (tidak di-scope per akun/UID), karena aplikasi
/// ini dipakai untuk 1 ESP32 / 1 lahan saja.
///
/// Struktur database:
///   /sensor -> pembacaan sensor terbaru (suhu, kelembaban, ketinggian air
///              tandon, tinggi tanaman, status ESP32, waktu update terakhir)
///
/// Ini SATU-SATUNYA node yang dipakai aplikasi - firmware ESP32 juga hanya
/// menulis ke /sensor (lihat greenhouse_final.ino), karena halaman Grafik,
/// Riwayat, dan Pengaturan sudah dihapus dari aplikasi sehingga node lain
/// (/fuzzy, /tanaman, /pengaturan, /log, /riwayat_harian) tidak diperlukan.
class RealtimeDB {
  static final DatabaseReference _db = FirebaseDatabase.instance.ref();

  static DatabaseReference get sensorRef => _db.child('sensor');
}