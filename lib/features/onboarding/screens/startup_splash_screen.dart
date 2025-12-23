import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import '../../../../core/constants/app_colors.dart';
import 'package:orbit/features/auth/screens/auth_wrapper.dart';
import 'package:orbit/features/onboarding/screens/splash_language_screen.dart';

class StartupSplashScreen extends StatefulWidget {
  final bool seenGuidelines;
  const StartupSplashScreen({super.key, required this.seenGuidelines});

  @override
  State<StartupSplashScreen> createState() => _StartupSplashScreenState();
}

class _StartupSplashScreenState extends State<StartupSplashScreen> {
  @override
  void initState() {
    super.initState();
    _navigateToNext();
  }

  Future<void> _navigateToNext() async {
    await Future.delayed(const Duration(seconds: 3));
    if (!mounted) return;

    // Fix: Ensure we only navigate if this screen is still the active top route.
    // This prevents background splash screens (in deep-link stacks) from redirecting.
    if (ModalRoute.of(context)?.isCurrent != true) return;

    // Fix: Explicitly check web URL to avoid redirecting when on admin paths
    // This handles cases where Flutter Web stacks routes unexpectedly.
    if (kIsWeb) {
      final currentUrl = Uri.base.toString();
      if (currentUrl.contains('/asif/')) return;
    }

    if (widget.seenGuidelines) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const AuthWrapper()),
      );
    } else {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const SplashLanguageScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            const Spacer(),
            
            // Logo Section
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
             ClipOval(
               child: Image.asset(
                 'assets/images/logo.JPG',
                 height: 120,
                 width: 120,
                 fit: BoxFit.cover,
               ),
             ),
                   const SizedBox(height: 16),
                   const Text(
                     'Orbit',
                     style: TextStyle(
                       fontSize: 32,
                       fontWeight: FontWeight.bold,
                       color: AppColors.primary,
                       letterSpacing: 1.2,
                     ),
                   ),
                   const SizedBox(height: 8),
                   const Text(
                     'Connect. Trade. Orbit.',
                     style: TextStyle(
                       fontSize: 16,
                       color: AppColors.textSecondary,
                       fontWeight: FontWeight.w500,
                     ),
                   ),
                ],
              ),
            ),
            
            const Spacer(),
            
            // Copyright
            const Padding(
              padding: EdgeInsets.only(bottom: 24.0),
              child: Text(
                'Copyright @2025',
                style: TextStyle(
                  color: Colors.grey,
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
