import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/app_error_view.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:orbit/features/management/screens/settings_screen.dart';
import '../../../../core/widgets/user_avatar.dart';
import '../../auth/screens/trial_celebration_modal.dart';
import 'payment_methods_screen.dart';
import 'subscription_plans_screen.dart';
import 'history_screen.dart';
import '../../selling_studio/screens/my_listings_screen.dart';
import '../../selling_studio/screens/my_listings_screen.dart';
import '../../feed/screens/favorites_screen.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../auth/providers/user_provider.dart';
import '../../auth/repositories/auth_repository.dart';
import '../repositories/app_rating_repository.dart';
import '../repositories/seller_stats_repository.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final userAsync = ref.watch(userProvider);
    
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA), // Light Gray background
      body: userAsync.when(
        data: (user) {
          if (user == null) return const Center(child: Text("User not found"));
          return CustomScrollView(
            slivers: [
              // Header with Overlap Safe Layout
              SliverToBoxAdapter(
                child: SizedBox(
                  // Total height = Background (280) + Overhang (~60)
                  height: 340, 
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      // Green Background
                      Positioned(
                        top: 0, left: 0, right: 0,
                        height: 280,
                        child: Container(
                          decoration: const BoxDecoration(
                             color: Color(0xFF006A4E), // Deep Teal
                             borderRadius: BorderRadius.only(
                               bottomLeft: Radius.circular(24),
                               bottomRight: Radius.circular(24),
                             ),
                          ),
                          child: SafeArea(
                            child: Column(
                              children: [
                                Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                       Row(
                                         children: [
                                           ClipOval(
                                             child: Image.asset(
                                               'assets/images/logo.JPG',
                                               height: 32,
                                               width: 32,
                                               fit: BoxFit.cover,
                                             ),
                                           ),
                                           const SizedBox(width: 8),
                                           const Text('Orbit', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
                                         ],
                                       ),
                                       Row(
                                         children: [
                                           GestureDetector(
                                             onTap: () {
                                               Navigator.push(
                                                 context, 
                                                 MaterialPageRoute(builder: (context) => const SettingsScreen())
                                               );
                                             },
                                             child: const Icon(Icons.settings, color: Colors.white),
                                           ),
                                           const SizedBox(width: 16),
                                           const Icon(Icons.more_vert, color: Colors.white),
                                         ],
                                       ),
                                    ],
                                  ),
                                ),
                                // Avatar and Name
                                Column(
                                  children: [
                                     Stack(
                                       children: [
                                         Container(
                                           padding: const EdgeInsets.all(4),
                                           decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                                           child: UserAvatar(
                                             imageUrl: user.photoUrl,
                                             radius: 40,
                                           ),
                                         ),
                                         if (user.isVerified)
                                           Positioned(
                                              right: 0,
                                              bottom: 0,
                                              child: Container(
                                                padding: const EdgeInsets.all(4),
                                                decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
                                                child: const Icon(Icons.check, color: Colors.white, size: 12),
                                              ),
                                           ),
                                       ],
                                     ),
                                     const SizedBox(height: 8),
                                     Row(
                                       mainAxisAlignment: MainAxisAlignment.center,
                                       children: [
                                         Text(
                                           user.displayName ?? 'Orbit User',
                                           style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 20),
                                         ),
                                         if (user.isVerified) ...[
                                           const SizedBox(width: 4),
                                           const Icon(Icons.verified, color: AppColors.secondary, size: 18),
                                         ],
                                       ],
                                     ),
                                     Text(
                                       user.email ?? user.phoneNumber ?? '',
                                       style: const TextStyle(color: Colors.white70, fontSize: 12),
                                     ),
                                     const SizedBox(height: 4),
                                     Row(
                                       mainAxisAlignment: MainAxisAlignment.center,
                                       children: [
                                         const Icon(Icons.location_on, color: AppColors.secondary, size: 12),
                                         const SizedBox(width: 4),
                                         const Text('Dhaka, Bangladesh', style: TextStyle(color: Colors.white, fontSize: 12)),
                                       ],
                                     ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                  
                      // Boost Card - Positioned relative to the 340px container
                      // Ideally we want it to hang below the 280px mark.
                      // Let's position it at the bottom of our 340px container, 
                      // or specifically: top = 280 - (height/2)? No, we just want it to overlap.
                      // Let's say we want 60px stick out.
                      Positioned(
                        top: 240, // 280 (green bottom) - 40 (overlap)
                        left: 16,
                        right: 16,
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFFFFB800), Color(0xFFFF8F00)], 
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                               BoxShadow(color: Colors.orange.withOpacity(0.3), blurRadius: 10, offset: const Offset(0, 5)),
                            ],
                          ),
                           child: Row(
                             mainAxisAlignment: MainAxisAlignment.spaceBetween,
                             children: [
                               Column(
                                 crossAxisAlignment: CrossAxisAlignment.start,
                                 children: [
                                     Row(
                                       children: [
                                         const Icon(Icons.bolt, color: Colors.white, size: 18),
                                         const SizedBox(width: 4),
                                         Text(l10n.boostCredits, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                                       ],
                                     ),
                                     const SizedBox(height: 4),
                                     Text(user.boostCredits.toString(), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 32)),
                                     const Text('Boost Credits Available', style: TextStyle(color: Colors.white70, fontSize: 10)),
                                 ],
                               ),
                               Container(
                                 decoration: BoxDecoration(
                                   color: Colors.white,
                                   borderRadius: BorderRadius.circular(20),
                                 ),
                                 child: Material(
                                   color: Colors.transparent,
                                   child: InkWell(
                                     borderRadius: BorderRadius.circular(20),
                                     onTap: () {
                                       showDialog(
                                         context: context,
                                         builder: (context) => AlertDialog(
                                           title: const Text('Buy Boost Credits'),
                                           content: const Text('Get 10 Boost Credits for only 69 TK!'),
                                           shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                           actions: [
                                             TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
                                             ElevatedButton(
                                               onPressed: () {
                                                  Navigator.pop(context); 
                                                  Navigator.push(context, MaterialPageRoute(builder: (_) => 
                                                    const PaymentMethodsScreen(amountToPay: 69, purchaseItem: '10 Boost Credits')));
                                               },
                                               style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
                                               child: const Text('Buy Now', style: TextStyle(color: Colors.white)),
                                             ),
                                           ],
                                         ),
                                       );
                                     },
                                     child: Padding(
                                       padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                       child: Row(
                                         children: [
                                           const Icon(Icons.add, size: 14, color: Color(0xFFFF8F00)),
                                           const SizedBox(width: 4),
                                           Text(l10n.buyMore, style: const TextStyle(color: Color(0xFFFF8F00), fontWeight: FontWeight.bold, fontSize: 12)),
                                         ],
                                       ),
                                     ),
                                   ),
                                 ),
                               ),
                             ],
                           ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              
              // We removed the separate spacer since we built it into the header container height
              // But we might want a small margin if needed, or just let the body start.
              // The 340 height includes the card sticking out.
              // The next sliver will start AFTER 340.
              // So we don't need the 80 spacer anymore unless we want MORE space. 
              const SliverToBoxAdapter(child: SizedBox(height: 20)),
          
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                children: [
                  // Stats Row
                  Row(
                     mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                     children: [
                        _StatItem(value: user.stats.posts.toString(), label: l10n.posts),
                        Container(width: 1, height: 40, color: Colors.grey.shade300),
                        _StatItem(value: user.stats.sold.toString(), label: l10n.sold), // Localize numbers in real app
                        Container(width: 1, height: 40, color: Colors.grey.shade300),
                        _StatItem(value: user.stats.rating.toString(), label: l10n.rating),
                     ],
                  ),
                  const SizedBox(height: 24),
                  
                   // Trust Badges
                   _SectionHeader(title: l10n.trustBadges),
                   const SizedBox(height: 12),
                   Container(
                     padding: const EdgeInsets.all(16),
                     decoration: BoxDecoration(
                       color: const Color(0xFFE0F7FA), // Light Cyan
                       borderRadius: BorderRadius.circular(16),
                     ),
                     child: Consumer(
                       builder: (context, ref, child) {
                         final topSellerAsync = ref.watch(topSellerStatusProvider(user.stats.sold));
                         final isTopSeller = topSellerAsync.value ?? false;
                         
                         final hasPhone = user.phoneNumber != null && user.phoneNumber!.isNotEmpty;
                         final hasEmail = user.email != null && user.email!.isNotEmpty;
                         final isHighRated = user.stats.rating >= 4.5 && user.stats.reviewCount > 0;

                         return Column(
                           children: [
                             Row(
                               mainAxisAlignment: MainAxisAlignment.spaceAround,
                               children: [
                                 _TrustBadge(
                                   icon: hasPhone ? Icons.phone_android : Icons.phone_locked, // different icon if missing?
                                   label: l10n.phoneVerified, 
                                   color: hasPhone ? const Color(0xFF00695C) : Colors.grey,
                                   isActive: hasPhone,
                                 ),
                                 _TrustBadge(
                                   icon: hasEmail ? Icons.mark_email_read : Icons.mail, // mark_email_read or mail
                                   label: l10n.emailVerified, 
                                   color: hasEmail ? const Color(0xFF00695C) : Colors.grey,
                                   isActive: hasEmail,
                                 ),
                               ],
                             ),
                             const SizedBox(height: 16),
                             Row(
                               mainAxisAlignment: MainAxisAlignment.spaceAround,
                               children: [
                                  // Top Seller Badge (Dynamic)
                                  if (isTopSeller)
                                     _TrustBadge(icon: Icons.star, label: l10n.topSeller, color: const Color(0xFFFFB800), isActive: true)
                                  else
                                     _TrustBadge(icon: Icons.store, label: 'Standard Seller', color: Colors.grey, isActive: false),

                                  // High Rated / Quick Reply
                                  if (isHighRated)
                                     _TrustBadge(icon: Icons.thumb_up, label: 'Highly Rated', color: const Color(0xFFFF5A5F), isActive: true)
                                  else
                                     _TrustBadge(icon: Icons.timer, label: l10n.quickReply, color: Colors.grey, isActive: false),
                               ],
                             ),
                           ],
                         );
                       },
                     ),
                   ),
                   const SizedBox(height: 24),

                   // Quick Actions
                   _SectionHeader(title: l10n.quickActions),
                   const SizedBox(height: 12),
                   Row(
                     mainAxisAlignment: MainAxisAlignment.spaceBetween,
                     children: [
                       _QuickAction(
                         icon: Icons.inventory_2, 
                         label: l10n.myPosts, 
                         color: const Color(0xFF006A4E),
                         onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MyListingsScreen())),
                       ),
                       _QuickAction(
                         icon: Icons.favorite, 
                         label: l10n.favorites, 
                         color: const Color(0xFFFFB800),
                         onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const FavoritesScreen())),
                       ),
                       _QuickAction(
                         icon: Icons.bookmark, 
                         label: l10n.saved, 
                         color: const Color(0xFFFF5A5F),
                         // Reusing Favorites Screen for Saved for now, or could query a separate 'savedBy' list if needed
                         onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const FavoritesScreen())),
                       ),
                       _QuickAction(
                         icon: Icons.history, 
                         label: l10n.history, 
                         color: const Color(0xFF9C27B0),
                         onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const HistoryScreen())),
                       ), 
                     ],
                   ),
                   const SizedBox(height: 24),
                   

                   const SizedBox(height: 24),
                   
                   // Premium Banner (Dynamic)
                   Builder(
                     builder: (context) {
                       final planName = user.subscriptionPlan;
                       final expiry = user.subscriptionExpiry;
                       final hasActivePlan = planName != null && expiry != null && expiry.isAfter(DateTime.now());
                       
                       if (!hasActivePlan) {
                         // Default Sales Banner if no plan
                         return Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(colors: [Color(0xFF7C4DFF), Color(0xFF536DFE)]),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Column(
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                     const Icon(Icons.verified, color: Colors.amber, size: 20),
                                     const SizedBox(width: 8),
                                     Text(l10n.premiumMember, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
                                  ],
                                ),
                                 const SizedBox(height: 8),
                                 const Text('Upgrade to unlock limit and get badge', style: TextStyle(color: Colors.white70, fontSize: 12)),
                                 const SizedBox(height: 16),
                                 ElevatedButton(
                                   onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SubscriptionPlansScreen())),
                                   style: ElevatedButton.styleFrom(
                                     backgroundColor: Colors.white,
                                     foregroundColor: const Color(0xFF536DFE),
                                     padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                                   ),
                                   child: Text(l10n.upgradeNow),
                                 ),
                              ],
                            ),
                         );
                       } else {
                         // Active Plan Banner
                         final daysLeft = expiry.difference(DateTime.now()).inDays;
                         
                         return Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(colors: [Color(0xFF00C853), Color(0xFF64DD17)]), // Green Gradient for Active
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: [BoxShadow(color: Colors.green.withOpacity(0.3), blurRadius: 10, offset: const Offset(0, 5))],
                            ),
                            child: Column(
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                     const Icon(Icons.verified_user, color: Colors.white, size: 24),
                                     const SizedBox(width: 8),
                                     Flexible(child: Text(planName, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18), overflow: TextOverflow.ellipsis)),
                                  ],
                                ),
                                 const SizedBox(height: 8),
                                 Text(
                                   'Plan Active • $daysLeft days remaining',
                                   style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w500),
                                 ),
                                 if (daysLeft < 7) ...[
                                   const SizedBox(height: 16),
                                   ElevatedButton(
                                     onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SubscriptionPlansScreen())),
                                     style: ElevatedButton.styleFrom(
                                       backgroundColor: Colors.white,
                                       foregroundColor: const Color(0xFF00C853),
                                       padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                                     ),
                                     child: const Text('Renew Plan'),
                                   ),
                                 ],
                              ],
                            ),
                         );
                       }
                     }
                   ),
                   const SizedBox(height: 24),
                   
                   // Menu Options
                   _MenuOption(
                     icon: Icons.payment, 
                     title: l10n.paymentMethods,
                     onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PaymentMethodsScreen())),
                   ),
                   _MenuOption(
                     icon: Icons.logout, 
                     title: 'Logout', // TODO: Add to l10n
                     onTap: () async {
                       await ref.read(authRepositoryProvider).signOut();
                     },
                     backgroundColor: const Color(0xFFFFEBEE),
                     iconColor: Colors.red,
                     textColor: Colors.red,
                   ),
                   
                   // Dynamic App Rating
                   Consumer(
                     builder: (context, ref, child) {
                       final ratingAsync = ref.watch(appRatingStreamProvider);
                       final rating = ratingAsync.value ?? 0.0;
                       
                       return _MenuOption(
                         icon: Icons.star, 
                         title: 'Rate Orbit ${rating > 0 ? "($rating ★)" : ""}',
                         onTap: () => _showRateAppDialog(context, ref),
                       );
                     },
                   ),
                   
                   const SizedBox(height: 100), // Bottom Nav Space
                ],
              ),
            ),
          ),
        ],
      );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => AppErrorView(error: err),
      ),
    );
  }

  void _showRateAppDialog(BuildContext context, WidgetRef ref) {
    int rating = 0;
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            title: const Text('Rate Orbit', textAlign: TextAlign.center),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('How was your experience?', textAlign: TextAlign.center),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(5, (index) {
                    return IconButton(
                      onPressed: () => setState(() => rating = index + 1),
                      icon: Icon(
                        index < rating ? Icons.star : Icons.star_border,
                        color: Colors.amber,
                        size: 32,
                      ),
                    );
                  }),
                ),
                if (rating > 0)
                   Padding(
                     padding: const EdgeInsets.only(top: 16.0),
                     child: Text(
                       rating == 5 ? 'Awesome! Thanks!' : 'Tell us how to improve.',
                       style: const TextStyle(fontWeight: FontWeight.bold),
                     ),
                   )
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context), 
                child: const Text('Maybe Later'),
              ),
              ElevatedButton(
                onPressed: rating == 0 ? null : () async {
                   final user = ref.read(userProvider).value;
                   if (user == null) return;

                   // Submit rating to repository
                   final success = await ref.read(appRatingRepositoryProvider).submitRating(user.uid, rating);
                   
                   if (!context.mounted) return;
                   Navigator.pop(context);
                   
                   if (success) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(rating > 3 ? 'Thank you for your love!' : 'Thanks for your feedback!')),
                      );
                   } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('You have already rated the app!')),
                      );
                   }
                },
                child: const Text('Submit'),
              ),
            ],
          );
        }
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  final String value;
  final String label;
  const _StatItem({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20, color: AppColors.textPrimary)),
        Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final String? action;
  const _SectionHeader({required this.title, this.action});

  @override
  Widget build(BuildContext context) {
    // Split title for coloring if it contains separator
    final parts = title.split('•');
    final displayTitle = parts.last.trim(); // Use English/Main part or handle localization better if clean string
    
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
         Text(displayTitle, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.textPrimary)),
         if (action != null)
           Text(action!, style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 12)),
      ],
    );
  }
}

class _TrustBadge extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final bool isActive;
  
  const _TrustBadge({required this.icon, required this.label, required this.color, this.isActive = true});

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: isActive ? 1.0 : 0.5,
      child: Row(
        children: [
          Container(
             padding: const EdgeInsets.all(8),
             decoration: BoxDecoration(color: color, shape: BoxShape.circle),
             child: Icon(icon, color: Colors.white, size: 16),
          ),
          const SizedBox(width: 8),
          Text(label, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: isActive ? AppColors.textPrimary : Colors.grey)),
        ],
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  
  const _QuickAction({
    required this.icon, 
    required this.label, 
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
             width: 60, height: 60,
             decoration: BoxDecoration(
               color: color,
               borderRadius: BorderRadius.circular(16),
               boxShadow: [BoxShadow(color: color.withOpacity(0.3), blurRadius: 8, offset: const Offset(0, 4))],
             ),
             child: Icon(icon, color: Colors.white, size: 28),
          ),
          const SizedBox(height: 8),
          Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
        ],
      ),
    );
  }
}

class _MenuOption extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;
  
  const _MenuOption({
    required this.icon, 
    required this.title,
    required this.onTap,
    this.textColor = AppColors.textPrimary,
    this.iconColor = AppColors.primary,
    this.backgroundColor = Colors.white,
  });
  
  final Color textColor;
  final Color iconColor;
  final Color backgroundColor;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Row(
          children: [
             Icon(icon, color: iconColor), 
             const SizedBox(width: 16),
             Expanded(child: Text(title, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: textColor))),
             const Icon(Icons.arrow_forward_ios, size: 14, color: Colors.grey),
          ],
        ),
      ),
    );
  }
}
