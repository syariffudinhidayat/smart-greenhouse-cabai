import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:device_preview/device_preview.dart';
import 'firebase_options.dart';
import 'Pages/login_page.dart';
import 'Services/theme_service.dart';
import 'Services/language_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  // Muat tema & bahasa tersimpan sebelum runApp, supaya tidak "kedip"
  // ke default dulu saat aplikasi dibuka.
  await ThemeService.instance.load();
  await LanguageService.instance.load();

  runApp(
    DevicePreview(
      // Cuma aktif pas development (debug/profile), otomatis mati saat build release
      // jadi aman, nggak kebawa ke app yang di-publish/di-demo-kan beneran.
      enabled: !kReleaseMode,
      builder: (context) => const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Dengarkan perubahan ThemeService supaya MaterialApp otomatis rebuild
    // kalau ada perubahan tema tersimpan (mode/warna).
    return AnimatedBuilder(
      animation: ThemeService.instance,
      builder: (context, _) {
        final seed = ThemeService.instance.seedColor;
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'Monitoring Penyiraman',
          themeMode: ThemeService.instance.mode,
          theme: ThemeData(
            useMaterial3: true,
            colorSchemeSeed: seed,
            brightness: Brightness.light,
          ),
          darkTheme: ThemeData(
            useMaterial3: true,
            colorSchemeSeed: seed,
            brightness: Brightness.dark,
          ),
          // 3 baris ini yang bikin bingkai HP muncul di layar dev kamu
          useInheritedMediaQuery: true,
          locale: DevicePreview.locale(context),
          builder: DevicePreview.appBuilder,
          home: const LoginPage(),
        );
      },
    );
  }
}