import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../models/user_model.dart';
import '../screens/auth/login_screen.dart';
import '../screens/home/admin_home_screen.dart';
import '../screens/home/participant_home_screen.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../widgets/custom_button.dart';
import '../widgets/state_widgets.dart';

/// Wrapper untuk memantau status login Firebase Auth dan mengarahkan pengguna
/// ke dashboard yang sesuai berdasarkan role ('admin' atau 'participant').
class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    final authService = AuthService();
    final firestoreService = FirestoreService();

    return StreamBuilder<User?>(
      stream: authService.authStateChanges,
      builder: (context, authSnapshot) {
        if (authSnapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: LoadingIndicator(message: 'Memeriksa sesi login...'),
          );
        }

        final firebaseUser = authSnapshot.data;
        if (firebaseUser == null) {
          return const LoginScreen();
        }

        // Jika sudah login, ambil data profil & role dari Firestore.
        return StreamBuilder<UserModel?>(
          stream: firestoreService.streamUserProfile(firebaseUser.uid),
          builder: (context, userSnapshot) {
            if (userSnapshot.connectionState == ConnectionState.waiting) {
              return const Scaffold(
                body: LoadingIndicator(message: 'Memuat profil pengguna...'),
              );
            }

            if (userSnapshot.hasError) {
              return Scaffold(
                body: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      ErrorState(
                        message:
                            'Gagal memuat profil pengguna: ${userSnapshot.error}',
                      ),
                      const SizedBox(height: 16),
                      CustomButton(
                        text: 'Keluar',
                        isOutlined: true,
                        onPressed: () => authService.logout(),
                      ),
                    ],
                  ),
                ),
              );
            }

            final userProfile = userSnapshot.data;
            if (userProfile == null) {
              return Scaffold(
                body: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const EmptyState(
                        icon: Icons.person_off_outlined,
                        title: 'Profil Belum Tersedia',
                        subtitle:
                            'Data profil tidak ditemukan di Firestore. Silakan keluar dan coba masuk kembali.',
                      ),
                      const SizedBox(height: 16),
                      CustomButton(
                        text: 'Keluar',
                        isOutlined: true,
                        onPressed: () => authService.logout(),
                      ),
                    ],
                  ),
                ),
              );
            }

            if (userProfile.role == 'admin') {
              return AdminHomeScreen(user: userProfile);
            }
            return ParticipantHomeScreen(user: userProfile);
          },
        );
      },
    );
  }
}
