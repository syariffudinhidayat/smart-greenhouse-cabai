import 'dart:async';
import 'package:flutter/material.dart';

import '../Models/sensor_model.dart';
import '../Services/realtime_db.dart';
import '../Services/language_service.dart';
import '../Services/theme_service.dart';
import '../Services/auth_service.dart';
import 'login_page.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  SensorModel? sensor;
  String? errorMessage;

  StreamSubscription? _sensorSub;
  Timer? _staleCheckTimer;

  // esp32Online mempertimbangkan kesegaran data (last_update), bukan cuma
  // percaya field esp32_status - karena ESP32 tidak punya cara "bilang" ke
  // Firebase kalau dia mati (tidak ada onDisconnect terkonfigurasi di
  // firmware), jadi field esp32_status bisa "kejebak" Online selamanya
  // walau ESP32 sudah mati/lepas dari WiFi. Kalau data terakhir masuk lebih
  // dari 15 detik lalu (ESP32 kirim tiap 5 detik), dianggap offline.
  bool get esp32Online {
    if (sensor?.esp32Status != "Online") return false;
    if (sensor?.lastUpdate == null || sensor!.lastUpdate == '-') return false;
    try {
      final last = DateTime.parse(sensor!.lastUpdate);
      return DateTime.now().difference(last).inSeconds < 15;
    } catch (_) {
      return false;
    }
  }

  @override
  void initState() {
    super.initState();

    LanguageService.instance.addListener(_onLanguageChanged);
    ThemeService.instance.addListener(_onLanguageChanged);

    _sensorSub = RealtimeDB.sensorRef.onValue.listen((event) {
      if (!mounted) return;
      final data = event.snapshot.value as Map?;
      if (data != null) {
        setState(() {
          sensor = SensorModel.fromMap(data);
          errorMessage = null;
        });
      }
    }, onError: (Object error) {
      if (mounted) setState(() => errorMessage = error.toString());
    });

    // Timer terpisah supaya status ONLINE/OFFLINE ikut ke-refresh walau
    // tidak ada data baru masuk dari stream (misal saat ESP32 mati total),
    // karena tanpa ini UI cuma rebuild saat ada perubahan data sensor.
    _staleCheckTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (mounted) setState(() {});
    });
  }

  void _onLanguageChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    LanguageService.instance.removeListener(_onLanguageChanged);
    ThemeService.instance.removeListener(_onLanguageChanged);
    _sensorSub?.cancel();
    _staleCheckTimer?.cancel();
    super.dispose();
  }

  Future<void> _logout() async {
    await AuthService.logout();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginPage()),
          (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    if (sensor == null) {
      return Scaffold(
        backgroundColor: ThemeService.instance.backgroundColor,
        body: Center(
          child: errorMessage != null
              ? Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline, color: Colors.red, size: 40),
                const SizedBox(height: 12),
                Text(LanguageService.t('error_load_data'),
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                const SizedBox(height: 8),
                Text(errorMessage!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.red, fontSize: 12)),
              ],
            ),
          )
              : const CircularProgressIndicator(),
        ),
      );
    }

    return Scaffold(
      backgroundColor: ThemeService.instance.backgroundColor,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(scheme),
              const SizedBox(height: 24),

              _sensorCard(Icons.thermostat_rounded, LanguageService.t('label_suhu'),
                  "${sensor!.suhu.toStringAsFixed(1)} °C", scheme),
              const SizedBox(height: 14),
              _sensorCard(Icons.grass_rounded, LanguageService.t('label_kelembaban_tanah'),
                  "${sensor!.kelembabanTanah.toStringAsFixed(0)} %", scheme),
              const SizedBox(height: 14),
              _sensorCard(Icons.water_drop_rounded, LanguageService.t('label_kelembaban_udara'),
                  "${sensor!.kelembabanUdara.toStringAsFixed(0)} %", scheme),
              const SizedBox(height: 14),
              _sensorCard(Icons.opacity_rounded, LanguageService.t('label_tinggi_air_tandon'),
                  "${sensor!.tinggiAir.toStringAsFixed(1)} cm", scheme),
              const SizedBox(height: 14),
              _sensorCard(Icons.eco_rounded, LanguageService.t('label_tinggi_tanaman'),
                  "${sensor!.tinggiTanaman} cm", scheme),

              const SizedBox(height: 26),
              Text(LanguageService.t('status_fuzzy_logic'),
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.white)),
              const SizedBox(height: 12),
              _fuzzyRow(LanguageService.t('label_tanah'), _kodeKategoriTanah(sensor!.kelembabanTanah)),
              const SizedBox(height: 10),
              _fuzzyRow(LanguageService.t('label_suhu'), _kodeKategoriSuhu(sensor!.suhu)),
              const SizedBox(height: 10),
              _fuzzyRow(LanguageService.t('label_udara'), _kodeKategoriUdara(sensor!.kelembabanUdara)),

              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------
  // HEADER (dengan tombol logout kecil, satu-satunya "aksi" yang tersisa)
  // ---------------------------------------------------------------------
  Widget _buildHeader(ColorScheme scheme) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(LanguageService.t('dashboard_title'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white)),
              const SizedBox(height: 2),
              Text(LanguageService.t('dashboard_tagline'),
                  style: const TextStyle(fontSize: 12.5, color: Color(0xFFB5B9C2))),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: (esp32Online ? Colors.green : Colors.red).withAlpha(24),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 7, height: 7,
                decoration: BoxDecoration(
                  color: esp32Online ? Colors.green : Colors.red,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Text(esp32Online ? LanguageService.t('online') : LanguageService.t('offline'),
                  style: TextStyle(
                      color: esp32Online ? Colors.green.shade400 : Colors.red.shade400,
                      fontWeight: FontWeight.bold, fontSize: 11)),
            ],
          ),
        ),
        IconButton(
          onPressed: _logout,
          padding: const EdgeInsets.only(left: 4),
          constraints: const BoxConstraints(),
          icon: const Icon(Icons.logout_rounded, size: 20, color: Color(0xFFB5B9C2)),
          tooltip: LanguageService.t('logout'),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------
  // KARTU SENSOR (gaya sederhana: ikon bulat + label + nilai)
  // ---------------------------------------------------------------------
  Widget _sensorCard(IconData icon, String label, String value, ColorScheme scheme) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8, offset: const Offset(0, 3))],
      ),
      child: Row(
        children: [
          Container(
            width: 44, height: 44,
            decoration: BoxDecoration(color: scheme.primary.withAlpha(28), shape: BoxShape.circle),
            child: Icon(icon, color: scheme.primary, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(label, style: const TextStyle(fontSize: 14.5, color: Color(0xFF3A3A3A), fontWeight: FontWeight.w600)),
          ),
          Text(value, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: scheme.primary)),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------
  // BARIS STATUS FUZZY (label kategori + bar warna, mirip referensi gambar)
  // Menerima KODE kategori (bukan teks tampilan) supaya warna tetap benar
  // walau bahasa aplikasi diganti - teks tampilannya baru diambil di sini
  // lewat LanguageService.t('kategori_...').
  // ---------------------------------------------------------------------
  Widget _fuzzyRow(String label, String kodeKategori) {
    final teksKategori = LanguageService.t('kategori_$kodeKategori');
    final warna = _warnaKategori(kodeKategori);
    return Row(
      children: [
        SizedBox(
          width: 60,
          child: Text(label, style: const TextStyle(fontSize: 13, color: Color(0xFFB5B9C2))),
        ),
        Expanded(
          child: Container(
            height: 34,
            alignment: Alignment.centerLeft,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(color: warna, borderRadius: BorderRadius.circular(10)),
            child: Text(teksKategori,
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12.5)),
          ),
        ),
      ],
    );
  }

  // Kode kategori internal (selalu Bahasa Indonesia/konstan, TIDAK
  // ditampilkan langsung ke user) - dipakai sebagai kunci pencarian warna
  // dan kunci LanguageService.t('kategori_...').
  String _kodeKategoriTanah(double v) {
    if (v < 40) return "kering";
    if (v < 70) return "lembab";
    return "basah";
  }

  String _kodeKategoriSuhu(double v) {
    if (v < 22) return "dingin";
    if (v < 32) return "optimal";
    return "panas";
  }

  String _kodeKategoriUdara(double v) {
    if (v < 40) return "rendah";
    if (v < 70) return "sedang";
    return "tinggi";
  }

  Color _warnaKategori(String kodeKategori) {
    switch (kodeKategori) {
      case "kering":
      case "panas":
        return const Color(0xFFB8601E);
      case "rendah":
        return const Color(0xFFCC8A00);
      case "basah":
      case "optimal":
      case "sedang":
        return const Color(0xFF2F8F3D);
      case "dingin":
        return const Color(0xFF1E6FB8);
      case "lembab":
        return const Color(0xFF5FA83A);
      case "tinggi":
        return const Color(0xFF1E6FB8);
      default:
        return Colors.grey;
    }
  }
}