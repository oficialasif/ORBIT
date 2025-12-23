import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import '../../feed/screens/main_screen.dart';

class TrialCelebrationModal extends StatelessWidget {
  const TrialCelebrationModal({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header (Yellow Background)
            Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.only(top: 32, bottom: 32),
                  decoration: const BoxDecoration(
                    color: AppColors.secondary, // Amber Gold
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(24),
                      topRight: Radius.circular(24),
                    ),
                  ),
                  child: Column(
                    children: [
                      Container(
                        width: 80,
                        height: 80,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Icon(
                          Icons.card_giftcard_rounded,
                          color: AppColors.secondary,
                          size: 48,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        l10n.welcomeOrbit,
                         textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                       Text(
                        'Welcome to Orbit!', // Fallback English for bilingual design visual
                         style: TextStyle(
                          fontSize: 14,
                          color: Colors.white.withOpacity(0.9),
                        ),
                      ),
                    ],
                  ),
                ),
                Positioned(
                  right: 16,
                  top: 16,
                  child: GestureDetector(
                    onTap: () => Navigator.of(context).pop(),
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.close, size: 20, color: Colors.grey),
                    ),
                  ),
                ),
              ],
            ),
        
            // Body
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                   // Green Card
                   Container(
                     width: double.infinity,
                     padding: const EdgeInsets.all(20),
                     decoration: BoxDecoration(
                       color: AppColors.primary,
                       borderRadius: BorderRadius.circular(16),
                     ),
                     child: Column(
                       children: [
                         Row(
                           mainAxisAlignment: MainAxisAlignment.spaceBetween,
                           children: [
                             Row(
                               children: [
                                 const Icon(Icons.bolt, color: AppColors.secondary, size: 28),
                                 const SizedBox(width: 8),
                                 Column(
                                   crossAxisAlignment: CrossAxisAlignment.start,
                                   children: [
                                     Text(
                                       l10n.trialOfferTitle,
                                       style: const TextStyle(
                                         color: Colors.white,
                                         fontSize: 18,
                                         fontWeight: FontWeight.bold,
                                       ),
                                     ),
                                     const Text(
                                       '7-Day Trial Offer',
                                       style: TextStyle(
                                         color: Colors.white70,
                                         fontSize: 10,
                                       ),
                                     ),
                                   ],
                                 ),
                               ],
                             ),
                             Container(
                               padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                               decoration: BoxDecoration(
                                 color: Colors.white.withOpacity(0.2),
                                 borderRadius: BorderRadius.circular(12),
                               ),
                               child: Text(
                                  l10n.credits12,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    height: 1.1,
                                  ),
                               ),
                             )
                           ],
                         ),
                         const SizedBox(height: 16),
                         Container(
                           width: double.infinity,
                           padding: const EdgeInsets.all(12),
                           decoration: BoxDecoration(
                             color: Colors.white.withOpacity(0.1),
                             borderRadius: BorderRadius.circular(12),
                           ),
                           child: Column(
                             children: [
                               Text(
                                 l10n.trialSuccessTitle,
                                 textAlign: TextAlign.center,
                                 style: const TextStyle(
                                   color: AppColors.secondary,
                                   fontWeight: FontWeight.bold,
                                   fontSize: 14,
                                 ),
                               ),
                               const SizedBox(height: 4),
                               const Text(
                                 "You've received 12 Boost Credits free!",
                                 textAlign: TextAlign.center,
                                 style: TextStyle(
                                   color: Colors.white70,
                                   fontSize: 10,
                                 ),
                               ),
                             ],
                           ),
                         ),
                       ],
                     ),
                   ),
        
                   const SizedBox(height: 24),
        
                   // Benefits List
                   _BenefitItem(
                     icon: Icons.rocket_launch,
                     title: l10n.benefit1Title,
                     subtitle: l10n.benefit1Desc,
                     color: const Color(0xFFFFF3E0),
                     iconColor: Colors.orange,
                   ),
                   const SizedBox(height: 16),
                   _BenefitItem(
                     icon: Icons.remove_red_eye,
                     title: l10n.benefit2Title,
                     subtitle: l10n.benefit2Desc,
                     color: const Color(0xFFE8F5E9),
                     iconColor: Colors.green,
                   ),
                   const SizedBox(height: 16),
                   _BenefitItem(
                      icon: Icons.flash_on,
                      title: l10n.benefit3Title,
                      subtitle: l10n.benefit3Desc,
                      color: const Color(0xFFFFEBEE),
                      iconColor: Colors.red,
                   ),
        
                   const SizedBox(height: 24),
        
                   // Info Box
                   Container(
                     padding: const EdgeInsets.all(12),
                     decoration: BoxDecoration(
                       color: Colors.grey.withOpacity(0.05),
                       borderRadius: BorderRadius.circular(12),
                     ),
                     child: Row(
                       crossAxisAlignment: CrossAxisAlignment.start,
                       children: [
                         const Icon(Icons.info_outline, size: 20, color: AppColors.primary),
                         const SizedBox(width: 8),
                         Expanded(
                           child: Text(
                             l10n.trialInfo,
                             style: const TextStyle(
                               fontSize: 12,
                               color: AppColors.textSecondary,
                               height: 1.4,
                             ),
                           ),
                         ),
                       ],
                     ),
                   ),
        
                   const SizedBox(height: 24),
        
                   // Buttons
                   SizedBox(
                     width: double.infinity,
                      height: 50,
                     child: ElevatedButton(
                       onPressed: () {
                         Navigator.of(context).pop(); // Close dialog
                         Navigator.pushReplacement(
                           context,
                           MaterialPageRoute(builder: (context) => const MainScreen()),
                         );
                       },
                       child: Row(
                         mainAxisAlignment: MainAxisAlignment.center,
                         children: [
                           Text(l10n.startNow),
                            const SizedBox(width: 8),
                            const Icon(Icons.arrow_forward_rounded, size: 20)
                         ],
                       ),
                     ),
                   ),
                   const SizedBox(height: 12),
                   SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        style: TextButton.styleFrom(
                          backgroundColor: Colors.grey.shade100,
                          foregroundColor: AppColors.textSecondary,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        ),
                        child: Text(l10n.remindLater),
                      ),
                   ),
                   
                   const SizedBox(height: 16),
                   
                   Text(
                     l10n.readTerms,
                     style: const TextStyle(
                       color: AppColors.textSecondary,
                       fontSize: 10,
                       decoration: TextDecoration.underline,
                     ),
                   ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BenefitItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final Color iconColor;

  const _BenefitItem({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: iconColor, size: 20),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                  color: AppColors.textPrimary,
                ),
              ),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
