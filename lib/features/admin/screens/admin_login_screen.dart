import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart' as import_firestore;
import 'package:orbit/core/services/rate_limiter_service.dart';
import 'package:orbit/core/utils/app_error_handler.dart';
import 'package:orbit/features/auth/repositories/auth_repository.dart';

class AdminLoginScreen extends ConsumerStatefulWidget {
  const AdminLoginScreen({super.key});

  @override
  ConsumerState<AdminLoginScreen> createState() => _AdminLoginScreenState();
}

class _AdminLoginScreenState extends ConsumerState<AdminLoginScreen> {
  String _error = '';
  bool _isLoading = false;

  Future<void> _handleGoogleLogin() async {
    setState(() {
      _isLoading = true;
      _error = '';
    });

    final rateLimiter = ref.read(rateLimiterServiceProvider);

    try {
      await rateLimiter.ensureAllowed(RateLimitAction.adminLogin);
      final authRepo = ref.read(authRepositoryProvider);

      // 1. Sign In with Google
      final credential = await authRepo.signInWithGoogle();

      if (credential == null || credential.user == null) {
        if (mounted) setState(() => _error = 'Sign In Cancelled');
        return;
      }

      // 2. Fetch User Data directly from Firestore
      final userDoc = await import_firestore.FirebaseFirestore.instance
          .collection('users')
          .doc(credential.user!.uid)
          .get();

      if (!userDoc.exists) {
        await rateLimiter.recordAttempt(RateLimitAction.adminLogin);
        if (mounted) setState(() => _error = 'User record not found.');
        return;
      }

      final userData = userDoc.data();
      final isAdmin = (userData?['isAdmin'] ?? false) == true;

      if (isAdmin) {
        await rateLimiter.reset(RateLimitAction.adminLogin);
        if (mounted) {
          Navigator.pushReplacementNamed(context, '/asif/dashboard');
        }
      } else {
        await rateLimiter.recordAttempt(RateLimitAction.adminLogin);
        await authRepo.signOut();
        if (mounted) {
          setState(() => _error = 'Access Denied: You are not an administrator.');
        }
      }
    } catch (e) {
      if (mounted) setState(() => _error = AppErrorHandler.getMessage(e, context: context));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.blueGrey.shade900,
      body: Center(
        child: Container(
          width: 400,
          padding: const EdgeInsets.all(32),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: const [BoxShadow(blurRadius: 20, color: Colors.black45)],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.security, size: 64, color: Colors.blueGrey),
              const SizedBox(height: 16),
              const Text('Restricted Access', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              const Text('Orbit Admin Panel', style: TextStyle(color: Colors.grey)),
              const SizedBox(height: 32),
              
              if (_isLoading)
                const CircularProgressIndicator()
              else
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _handleGoogleLogin,
                    icon: const Icon(Icons.login), // Or Google icon if available
                    label: const Text('Sign in with Google'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: Colors.black,
                      elevation: 2,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      side: const BorderSide(color: Colors.grey),
                    ),
                  ),
                ),

              if (_error.isNotEmpty) ...[
                const SizedBox(height: 24),
                Text(
                  _error, 
                  style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
                  textAlign: TextAlign.center,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
