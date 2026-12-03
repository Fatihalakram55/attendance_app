import 'package:firebase_auth/firebase_auth.dart';

/// Service yang menangani komunikasi dengan Firebase Authentication.
class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  /// Stream untuk memantau perubahan status login pengguna secara real-time.
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  /// Mendapatkan pengguna yang sedang login saat ini.
  User? get currentUser => _auth.currentUser;

  /// Mendaftarkan akun baru menggunakan email dan password.
  Future<UserCredential> register({
    required String email,
    required String password,
  }) async {
    return _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  /// Masuk ke aplikasi menggunakan email dan password.
  Future<UserCredential> login({
    required String email,
    required String password,
  }) async {
    return _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  /// Keluar dari akun yang sedang aktif.
  Future<void> logout() async {
    await _auth.signOut();
  }

  /// Mengubah kode error FirebaseAuth menjadi pesan bahasa Indonesia yang mudah dipahami.
  String getErrorMessage(Object error) {
    if (error is FirebaseAuthException) {
      switch (error.code) {
        case 'user-not-found':
        case 'wrong-password':
        case 'invalid-credential':
          return 'Email atau password salah.';
        case 'email-already-in-use':
          return 'Email sudah terdaftar. Silakan gunakan email lain.';
        case 'invalid-email':
          return 'Format email tidak valid.';
        case 'weak-password':
          return 'Password terlalu lemah. Gunakan minimal 6 karakter.';
        case 'user-disabled':
          return 'Akun ini telah dinonaktifkan.';
        case 'too-many-requests':
          return 'Terlalu banyak percobaan. Silakan coba lagi nanti.';
        case 'network-request-failed':
          return 'Koneksi internet bermasalah. Periksa jaringan Anda.';
        default:
          return error.message ?? 'Terjadi kesalahan autentikasi.';
      }
    }
    return 'Terjadi kesalahan. Silakan coba lagi.';
  }
}
