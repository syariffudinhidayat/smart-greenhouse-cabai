import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../Services/auth_service.dart';
import '../Services/language_service.dart';
import 'main_navigation.dart';
import 'register_page.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final emailC = TextEditingController();
  final passC = TextEditingController();

  bool isLoading = false;
  bool hidePassword = true;
  String errorText = '';

  Future<void> login() async {
    setState(() {
      isLoading = true;
      errorText = '';
    });

    try {
      await AuthService.login(
        emailC.text.trim(),
        passC.text.trim(),
      );

      if (!mounted) return;

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => const MainNavigation(),
        ),
      );
    } catch (e) {
      setState(() {
        errorText = LanguageService.t('login_error');
      });
    }

    setState(() {
      isLoading = false;
    });
  }

  Future<void> loginWithGoogle() async {
    setState(() {
      isLoading = true;
      errorText = '';
    });

    try {
      final user = await AuthService.signInWithGoogle();
      if (user == null) {
        // User membatalkan pemilihan akun Google, bukan error - diam saja.
        setState(() => isLoading = false);
        return;
      }

      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const MainNavigation()),
      );
    } catch (e) {
      setState(() {
        errorText = "Gagal masuk dengan Google. Coba lagi.";
      });
    }

    if (mounted) setState(() => isLoading = false);
  }

  Future<void> resetPassword() async {
    final resetEmailC = TextEditingController(text: emailC.text.trim());
    final formKey = GlobalKey<FormState>();
    String? localError;

    await showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            return AlertDialog(
              title: Text(LanguageService.t('reset_password_title')),
              content: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      LanguageService.t('reset_password_hint'),
                      style: const TextStyle(color: Colors.grey, fontSize: 13),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: resetEmailC,
                      keyboardType: TextInputType.emailAddress,
                      decoration: InputDecoration(
                        labelText: LanguageService.t('email'),
                        prefixIcon: const Icon(Icons.email),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                    if (localError != null) ...[
                      const SizedBox(height: 8),
                      Text(localError!, style: const TextStyle(color: Colors.red, fontSize: 12)),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: Text(LanguageService.t('cancel')),
                ),
                ElevatedButton(
                  onPressed: () async {
                    if (resetEmailC.text.trim().isEmpty) {
                      setDialogState(() => localError = 'Isi email dulu ya');
                      return;
                    }
                    try {
                      await AuthService.resetPassword(resetEmailC.text.trim());
                      if (!dialogContext.mounted) return;
                      Navigator.pop(dialogContext);
                      if (!mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(LanguageService.t('reset_password_sent'))),
                      );
                    } on FirebaseAuthException catch (e) {
                      setDialogState(() {
                        localError = e.code == 'user-not-found'
                            ? 'Email tidak terdaftar'
                            : 'Gagal mengirim link reset';
                      });
                    } catch (_) {
                      setDialogState(() => localError = 'Gagal mengirim link reset');
                    }
                  },
                  child: Text(LanguageService.t('reset_password_send')),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  void dispose() {
    emailC.dispose();
    passC.dispose();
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

              const SizedBox(height: 40),

              Container(
                width: 130,
                height: 130,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primary.withAlpha(28),
                  shape: BoxShape.circle,
                ),
                padding: const EdgeInsets.all(18),
                child: Image.asset(
                  'assets/images/logo_icon.png',
                  fit: BoxFit.contain,
                ),
              ),

              const SizedBox(height: 25),

              const Text(
                "Smart Watering",
                style: TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 8),

              const Text(
                "Sistem Monitoring Penyiraman Tanaman",
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.grey,
                ),
              ),

              const SizedBox(height: 40),

              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(25),
                  boxShadow: const [
                    BoxShadow(
                      color: Colors.black12,
                      blurRadius: 15,
                    ),
                  ],
                ),
                child: Column(
                  children: [

                    TextField(
                      controller: emailC,
                      decoration: InputDecoration(
                        labelText: LanguageService.t('email'),
                        prefixIcon: const Icon(Icons.email),
                        border: OutlineInputBorder(
                          borderRadius:
                          BorderRadius.circular(15),
                        ),
                      ),
                    ),

                    const SizedBox(height: 20),

                    TextField(
                      controller: passC,
                      obscureText: hidePassword,
                      decoration: InputDecoration(
                        labelText:
                        LanguageService.t('password'),
                        prefixIcon:
                        const Icon(Icons.lock),
                        suffixIcon: IconButton(
                          icon: Icon(
                            hidePassword
                                ? Icons.visibility
                                : Icons.visibility_off,
                          ),
                          onPressed: () {
                            setState(() {
                              hidePassword =
                              !hidePassword;
                            });
                          },
                        ),
                        border: OutlineInputBorder(
                          borderRadius:
                          BorderRadius.circular(15),
                        ),
                      ),
                    ),

                    const SizedBox(height: 8),

                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: isLoading ? null : resetPassword,
                        style: TextButton.styleFrom(
                          padding: EdgeInsets.zero,
                          minimumSize: const Size(50, 30),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: Text(
                          LanguageService.t('forgot_password'),
                          style: const TextStyle(fontSize: 13),
                        ),
                      ),
                    ),

                    const SizedBox(height: 10),

                    if (errorText.isNotEmpty)
                      Text(
                        errorText,
                        style: const TextStyle(
                          color: Colors.red,
                        ),
                      ),

                    const SizedBox(height: 20),

                    SizedBox(
                      width: double.infinity,
                      height: 55,
                      child: ElevatedButton(
                        style:
                        ElevatedButton.styleFrom(
                          backgroundColor:
                          Theme.of(context).colorScheme.primary,
                          foregroundColor:
                          Colors.white,
                          shape:
                          RoundedRectangleBorder(
                            borderRadius:
                            BorderRadius.circular(
                                15),
                          ),
                        ),
                        onPressed:
                        isLoading ? null : login,
                        child: isLoading
                            ? const SizedBox(
                          width: 25,
                          height: 25,
                          child:
                          CircularProgressIndicator(
                            color: Colors.white,
                          ),
                        )
                            : Text(
                          LanguageService.t(
                              'login'),
                          style:
                          const TextStyle(
                            fontSize: 18,
                            fontWeight:
                            FontWeight.bold,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 16),

                    Row(
                      children: [
                        const Expanded(child: Divider(color: Color(0xFFE2E2E2))),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          child: Text(
                            "atau",
                            style: TextStyle(color: Colors.grey.shade500, fontSize: 12),
                          ),
                        ),
                        const Expanded(child: Divider(color: Color(0xFFE2E2E2))),
                      ],
                    ),

                    const SizedBox(height: 16),

                    SizedBox(
                      width: double.infinity,
                      height: 55,
                      child: OutlinedButton(
                        onPressed: isLoading ? null : loginWithGoogle,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF1A1A1A),
                          side: const BorderSide(color: Color(0xFFE2E2E2)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(15),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Image.asset(
                              'assets/images/google_logo.png',
                              width: 22,
                              height: 22,
                            ),
                            const SizedBox(width: 12),
                            const Text(
                              "Masuk dengan Google",
                              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 10),

                    TextButton(
                      onPressed: () {
                        setState(() {
                          LanguageService
                              .isIndonesia =
                          !LanguageService
                              .isIndonesia;
                        });
                      },
                      child: Text(
                        LanguageService
                            .isIndonesia
                            ? "Switch to English"
                            : "Ganti ke Bahasa Indonesia",
                      ),
                    ),

                    TextButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const RegisterPage(),
                          ),
                        );
                      },
                      child: Text(LanguageService.t('no_account_yet')),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              const Text(
                "Version 1.0",
                style: TextStyle(
                  color: Colors.grey,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}