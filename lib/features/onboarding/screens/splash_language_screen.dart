import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/localization/locale_provider.dart';
import 'guidelines_screen.dart';

class SplashLanguageScreen extends ConsumerWidget {
  const SplashLanguageScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // We can use localization here if we want, but the design shows
    // static bilingual text. We will use static text to match the design EXACTLY,
    // but wire up the buttons to change the locale.
    
    return Scaffold(
      backgroundColor: AppColors.primary,
      body: SafeArea(
        child: Column(
          children: [
            const Spacer(flex: 2),
            
            // Logo
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
              ),
              child: const Icon(
                Icons.share_location_rounded, // Placeholder for the custom share icon
                color: AppColors.primary,
                size: 60,
              ),
            ),
            
            const SizedBox(height: 24),
            
            // App Name
            const Text(
              'Orbit',
              style: TextStyle(
                fontSize: 40,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            
            const SizedBox(height: 12),
            
            // Tagline
            Text(
              'Buy & Sell with Trust',
              style: TextStyle(
                fontSize: 16,
                color: AppColors.secondary,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              'বিশ্বাসের সাথে কিনুন ও বিক্রয় করুন',
              style: TextStyle(
                fontSize: 14,
                color: AppColors.secondary,
                fontWeight: FontWeight.w600,
              ),
            ),
            
            const Spacer(flex: 1),
            
            // Choose Language Header
            const Text(
              'Choose Your Language',
              style: TextStyle(
                fontSize: 18,
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
            const Text(
              'আপনার ভাষা নির্বাচন করুন',
              style: TextStyle(
                fontSize: 16,
                color: Colors.white,
                fontWeight: FontWeight.w500, // Medium
              ),
            ),
            
            const SizedBox(height: 24),
            
            // Language Buttons
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0),
              child: Column(
                children: [
                  _LanguageCard(
                    icon: _LanguageIcon(text: 'বাং', color: AppColors.primary),
                    title: 'বাংলা',
                    subtitle: 'Bangla',
                    borderColor: Colors.transparent,
                    onTap: () {
                      ref.read(localeProvider.notifier).setLocale(AppLocales.bangla);
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const GuidelinesScreen()),
                      );
                    },
                  ),
                  const SizedBox(height: 16),
                  _LanguageCard(
                    icon: _LanguageIcon(text: 'En', color: AppColors.secondary),
                    title: 'English',
                    subtitle: 'ইংরেজি', // Ingreji
                    borderColor: Colors.transparent, // Or selected state?
                    onTap: () {
                      ref.read(localeProvider.notifier).setLocale(AppLocales.english);
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const GuidelinesScreen()),
                      );
                    },
                  ),
                ],
              ),
            ),
            
            const Spacer(flex: 2),
            
            // Footer
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32.0),
              child: Column(
                children: [
                  const Text(
                    'You can change language anytime from settings',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'আপনি যেকোনো সময় সেটিংস থেকে ভাষা পরিবর্তন করতে পারবেন',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'Version 1.0.0',
                    style: TextStyle(
                      color: Colors.white38,
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            ),
            
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}

class _LanguageCard extends StatelessWidget {
  final Widget icon;
  final String title;
  final String subtitle;
  final Color borderColor;
  final VoidCallback onTap;

  const _LanguageCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.borderColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: borderColor, width: 2),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              icon,
              const SizedBox(width: 16),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
              const Spacer(),
              const Icon(
                Icons.arrow_forward_ios_rounded,
                color: AppColors.textSecondary,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LanguageIcon extends StatelessWidget {
  final String text;
  final Color color;

  const _LanguageIcon({required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 48,
      height: 48,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: 18,
        ),
      ),
    );
  }
}
