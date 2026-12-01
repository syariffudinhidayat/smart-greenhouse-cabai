import 'package:flutter/material.dart';

import 'dashboard_page.dart';

/// Sebelumnya halaman ini isinya BottomNavigationBar dengan 4 tab
/// (Dashboard, Grafik, Riwayat, Pengaturan). Sekarang app disederhanakan
/// jadi cuma satu halaman (Dashboard, read-only), jadi bottom nav dan
/// 3 halaman lainnya sudah tidak dipakai lagi - file grafik_page.dart,
/// riwayat_page.dart, dan pengaturan_page.dart aman dihapus dari project
/// kalau mau beres-beres (tidak lagi di-import di manapun).
class MainNavigation extends StatelessWidget {
  const MainNavigation({super.key});

  @override
  Widget build(BuildContext context) {
    return const DashboardPage();
  }
}