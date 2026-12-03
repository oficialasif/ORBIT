import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../core/constants/app_colors.dart';
import '../../feed/screens/main_screen.dart';
import '../providers/user_provider.dart';
import '../repositories/auth_repository.dart';
import 'login_screen.dart';

class AuthWrapper extends ConsumerWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (!snapshot.hasData) {
          return const LoginScreen();
        }

        final firebaseUser = snapshot.data!;
        final userAsync = ref.watch(userProvider);
        return userAsync.when(
          data: (userModel) {
            if (userModel == null) {
              // Backfill Firestore user document if a persisted Firebase Auth session lacks one.
              Future.microtask(
                () => ref.read(authRepositoryProvider).ensureUserProfile(firebaseUser),
              );
            }
            if (userModel != null && userModel.isBanned) {
              return _BannedAccountScreen(
                onSignOut: () => ref.read(authRepositoryProvider).signOut(),
              );
            }
            return const MainScreen();
          },
          loading: () => const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          ),
          error: (_, __) => const MainScreen(),
        );
      },
    );
  }
}

class _BannedAccountScreen extends StatelessWidget {
  final Future<void> Function() onSignOut;

  const _BannedAccountScreen({required this.onSignOut});

  @override
  Widget build(BuildContext context) {
    final isBn = Localizations.maybeLocaleOf(context)?.languageCode == 'bn';
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.block_rounded, size: 72, color: Colors.red),
                const SizedBox(height: 16),
                Text(
                  isBn ? 'অ্যাকাউন্ট স্থগিত করা হয়েছে' : 'Account Suspended',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  isBn
                      ? 'নীতিমালা লঙ্ঘনের কারণে আপনার অ্যাকাউন্টটি স্থগিত করা হয়েছে। বিস্তারিত জানতে সাপোর্টে যোগাযোগ করুন।'
                      : 'Your account has been suspended for violating Orbit policies. Please contact support for assistance.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppColors.textSecondary,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: onSignOut,
                    icon: const Icon(Icons.logout),
                    label: Text(isBn ? 'লগ আউট' : 'Sign Out'),
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
