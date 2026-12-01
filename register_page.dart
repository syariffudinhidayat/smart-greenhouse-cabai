import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../Services/auth_service.dart';
import '../Services/language_service.dart';
import 'main_navigation.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final emailC = TextEditingController();
  final passC = TextEditingController();
  final confirmC = TextEditingController();

  bool isLoading = false;
  bool hidePassword = true;
  bool hideConfirm = true;
  String errorText = '';

  Future<void> register() async {
    setState(() {
      isLoading = true;
      errorText = '';
    });

    if (passC.text != confirmC.text) {
      setState(() {
        isLoading = false;
        errorText = LanguageService.t('password_mismatch');
      });
      return;
    }

    try {
      await AuthService.register(
        emailC.text.trim(),
        passC.text.trim(),
      );

      if (!mounted) return;

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const MainNavigation()),
      );
    } on FirebaseAuthException catch (e) {
      setState(() {
        // Tampilkan pesan spesifik kalau ada, fallback ke pesan umum
        errorText = switch (e.code) {
          'email-already-in-use' => 'Email sudah terdaftar',
          'weak-password' => 'Kata sandi terlalu lemah (minimal 6 karakter)',
          'invalid-email' => 'Format email tidak valid',
          _ => LanguageService.t('register_error'),
        };
      });
    } catch (e) {
      setState(() {
        errorText = LanguageService.t('register_error');
      });
    }

    if (mounted) {
      setState(() => isLoading = false);
    }
  }

  @override
  void dispose() {
    emailC.dispose();
    passC.dispose();
    confirmC.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FC),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const SizedBox(height: 24),
              IconButton(
                alignment: Alignment.centerLeft,
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.arrow_back),
              ),
              const SizedBox(height: 8),
              Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primary.withAlpha(28),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.person_add_alt_1, size: 50, color: Theme.of(context).colorScheme.primary),
              ),
              const SizedBox(height: 20),
              Text(
                LanguageService.t('register_title'),
                style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              const Text(
                "Buat akun untuk memantau greenhouse cabai rawit kamu",
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey),
              ),
              const SizedBox(height: 32),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(25),
                  boxShadow: const [
                    BoxShadow(color: Colors.black12, blurRadius: 15),
                  ],
                ),
                child: Column(
                  children: [
                    TextField(
                      controller: emailC,
                      keyboardType: TextInputType.emailAddress,
                      decoration: InputDecoration(
                        labelText: LanguageService.t('email'),
                        prefixIcon: const Icon(Icons.email),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
                      ),
                    ),
                    const SizedBox(height: 20),
                    TextField(
                      controller: passC,
                      obscureText: hidePassword,
                      decoration: InputDecoration(
                        labelText: LanguageService.t('password'),
                        prefixIcon: const Icon(Icons.lock),
                        suffixIcon: IconButton(
                          icon: Icon(hidePassword ? Icons.visibility : Icons.visibility_off),
                          onPressed: () => setState(() => hidePassword = !hidePassword),
                        ),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
                      ),
                    ),
                    const SizedBox(height: 20),
                    TextField(
                      controller: confirmC,
                      obscureText: hideConfirm,
                      decoration: InputDecoration(
                        labelText: LanguageService.t('confirm_password'),
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          icon: Icon(hideConfirm ? Icons.visibility : Icons.visibility_off),
                          onPressed: () => setState(() => hideConfirm = !hideConfirm),
                        ),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
                      ),
                    ),
                    const SizedBox(height: 15),
                    if (errorText.isNotEmpty)
                      Text(errorText, style: const TextStyle(color: Colors.red)),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      height: 55,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Theme.of(context).colorScheme.primary,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                        ),
                        onPressed: isLoading ? null : register,
                        child: isLoading
                            ? const SizedBox(
                          width: 25,
                          height: 25,
                          child: CircularProgressIndicator(color: Colors.white),
                        )
                            : Text(
                          LanguageService.t('register'),
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: Text(LanguageService.t('already_have_account')),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}