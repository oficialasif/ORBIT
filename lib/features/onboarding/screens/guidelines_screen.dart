import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import '../../auth/screens/login_screen.dart';
import '../../auth/screens/auth_wrapper.dart';
import 'package:shared_preferences/shared_preferences.dart';

class GuidelinesScreen extends StatefulWidget {
  const GuidelinesScreen({super.key});

  @override
  State<GuidelinesScreen> createState() => _GuidelinesScreenState();
}

class _GuidelinesScreenState extends State<GuidelinesScreen> {
  Future<void> _finishOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('seen_guidelines', true);

    if (mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const AuthWrapper()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    // Hardcoded English/Bangla text for simplicity as requested "simple to understand"
    // Ideally use l10n but we want to ensure it's short.
    // We will use existing l10n keys where possible or simplified static text 
    // since the user wants specific changes.
    // Actually, let's keep it localized but simplify the structure.
    
    final l10n = AppLocalizations.of(context)!;
    
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
               const SizedBox(height: 20),
               const Icon(Icons.shield_outlined, size: 48, color: AppColors.primary),
               const SizedBox(height: 16),
               Text(
                 l10n.guidelinesTitle,
                 style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
               ),
               const SizedBox(height: 8),
               Text(
                 l10n.safeMarketplaceDesc,
                 style: const TextStyle(fontSize: 16, color: AppColors.textSecondary),
               ),
               
               const SizedBox(height: 32),
               
               // Simplified Rules List
               _SimpleRule(l10n.photoPolicy, l10n.photoRule1, Icons.camera_alt_outlined, const Color(0xFFE8F5E9)),
               const SizedBox(height: 16),
               _SimpleRule(l10n.communicationPolicy, l10n.commRule1, Icons.chat_bubble_outline, const Color(0xFFFFF3E0)),
               const SizedBox(height: 16),
               _SimpleRule(l10n.transactionPolicy, l10n.transRule1, Icons.handshake_outlined, const Color(0xFFE3F2FD)),

               const Spacer(),
               
               SizedBox(
                 width: double.infinity,
                 child: ElevatedButton(
                   onPressed: _finishOnboarding,
                   style: ElevatedButton.styleFrom(
                     backgroundColor: AppColors.primary,
                     padding: const EdgeInsets.symmetric(vertical: 16),
                     shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                   ),
                   child: Text(
                     l10n.iAgree,
                     style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
                   ),
                 ),
               ),
               const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}

class _SimpleRule extends StatelessWidget {
  final String title;
  final String description;
  final IconData icon;
  final Color bgColor;

  const _SimpleRule(this.title, this.description, this.icon, this.bgColor);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.textPrimary.withOpacity(0.7), size: 24),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.textPrimary)),
                const SizedBox(height: 4),
                Text(description, style: const TextStyle(fontSize: 14, color: AppColors.textSecondary)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
