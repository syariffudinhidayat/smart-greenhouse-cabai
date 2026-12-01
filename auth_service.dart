import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

class AuthService {
  static final FirebaseAuth _auth = FirebaseAuth.instance;
  static final GoogleSignIn _googleSignIn = GoogleSignIn();

  static User? get currentUser => _auth.currentUser;

  static Future<User?> login(
      String email,
      String password,
      ) async {
    final credential =
    await _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );

    return credential.user;
  }

  static Future<void> logout() async {
    await _googleSignIn.signOut();
    await _auth.signOut();
  }

  /// Login/daftar pakai akun Google - kalau akun Google-nya belum pernah
  /// dipakai sebelumnya, Firebase OTOMATIS bikin akun baru (jadi ini juga
  /// berfungsi sebagai "daftar" sekaligus, satu langkah).
  /// Return null kalau user membatalkan pemilihan akun Google (bukan error).
  static Future<User?> signInWithGoogle() async {
    final googleUser = await _googleSignIn.signIn();
    if (googleUser == null) return null; // dibatalkan user

    final googleAuth = await googleUser.authentication;
    final credential = GoogleAuthProvider.credential(
      accessToken: googleAuth.accessToken,
      idToken: googleAuth.idToken,
    );

    final userCredential = await _auth.signInWithCredential(credential);
    return userCredential.user;
  }

  /// Daftar akun baru dengan email & password.
  /// Melempar FirebaseAuthException kalau gagal (email sudah dipakai,
  /// password terlalu lemah, dll) - ditangani di UI pemanggil.
  static Future<User?> register(
      String email,
      String password,
      ) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    return credential.user;
  }

  /// Kirim email reset password ke alamat yang diberikan.
  /// Firebase akan mengirim link reset ke email tsb (jika terdaftar).
  static Future<void> resetPassword(String email) async {
    await _auth.sendPasswordResetEmail(email: email);
  }
}