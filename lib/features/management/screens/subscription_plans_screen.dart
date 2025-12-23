import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../auth/providers/user_provider.dart';
import 'payment_methods_screen.dart';

class SubscriptionPlansScreen extends ConsumerWidget {
  const SubscriptionPlansScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(userProvider).value;
    final currentPlan = user?.subscriptionPlan;

    // Helper to check if a plan is active (simple string check)
    bool isPlanActive(String titleKey) {
      if (currentPlan == null) return false;
      return currentPlan!.contains(titleKey); 
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: const Text('Upgrade Plan', style: TextStyle(color: Colors.black)),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
      ),
      body: SingleChildScrollView(
         padding: const EdgeInsets.all(24),
         child: Column(
           crossAxisAlignment: CrossAxisAlignment.center,
           children: [
             const Text(
               'Choose Your Power',
               style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
             ),
             const SizedBox(height: 8),
             const Text(
               'Unlock more listings and reach more buyers.',
               style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
             ),
             const SizedBox(height: 32),
             
             // Plan 1
             _PlanCard(
               title: 'Standard Premium',
               price: '299 TK',
               duration: '/month',
               features: const [
                 '30 Posts per month',
                 'Verified Seller Badge',
                 '5 Boost Credits',
               ],
               color: AppColors.secondary,
               buttonText: isPlanActive('Standard') ? 'Current Plan' : 'Select Standard',
               isActive: isPlanActive('Standard'),
               onTap: () {
                 if (isPlanActive('Standard')) return;
                 Navigator.push(context, MaterialPageRoute(builder: (_) => 
                   const PaymentMethodsScreen(amountToPay: 299, purchaseItem: 'Standard Premium (30 Posts)')));
               },
             ),
             
             const SizedBox(height: 24),
             
             // Plan 2
             _PlanCard(
               title: 'Pro Business',
               price: '499 TK',
               duration: '/month',
               features: const [
                 '80 Posts per month',
                 'Verified Seller Badge',
                 'Priority Support',
                 '15 Boost Credits',
               ],
               color: const Color(0xFF7C4DFF),
               isPopular: true,
               isActive: isPlanActive('Pro') || isPlanActive('Business'),
               buttonText: (isPlanActive('Pro') || isPlanActive('Business')) ? 'Current Plan' : 'Select Pro',
               onTap: () {
                 if (isPlanActive('Pro') || isPlanActive('Business')) return;
                 Navigator.push(context, MaterialPageRoute(builder: (_) => 
                   const PaymentMethodsScreen(amountToPay: 499, purchaseItem: 'Pro Business (80 Posts)')));
               },
             ),
           ],
         ),
      ),
    );
  }
}

class _PlanCard extends StatelessWidget {
  final String title;
  final String price;
  final String duration;
  final List<String> features;
  final Color color;
  final String buttonText;
  final VoidCallback onTap;
  final bool isPopular;
  final bool isActive;

  const _PlanCard({
    required this.title,
    required this.price,
    required this.duration,
    required this.features,
    required this.color,
    required this.buttonText,
    required this.onTap,
    this.isPopular = false,
    this.isActive = false,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveColor = isActive ? Colors.grey : color;
    
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            // Highlighting active plan with green border
            border: isActive 
                ? Border.all(color: Colors.green, width: 3) 
                : (isPopular ? Border.all(color: color, width: 2) : null),
            boxShadow: [
              BoxShadow(
                color: Colors.grey.withOpacity(0.1),
                blurRadius: 10,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                    Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: AppColors.textPrimary)),
                    if (isActive)
                        const Icon(Icons.check_circle, color: Colors.green, size: 28),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                   Text(price, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 32, color: effectiveColor)),
                   Text(duration, style: const TextStyle(fontSize: 14, color: AppColors.textSecondary, height: 2)),
                ],
              ),
              const SizedBox(height: 24),
              ...features.map((f) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  children: [
                    Icon(Icons.check_circle, size: 20, color: effectiveColor),
                    const SizedBox(width: 12),
                    Text(f, style: const TextStyle(fontSize: 14, color: AppColors.textSecondary)),
                  ],
                ),
              )),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: isActive ? null : onTap,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isActive ? Colors.green : color,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    disabledBackgroundColor: Colors.green, // Keep green when disabled/active
                    disabledForegroundColor: Colors.white, 
                  ),
                  child: Text(
                      isActive ? 'Your Current Plan' : buttonText, 
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)
                  ),
                ),
              ),
            ],
          ),
        ),
        // Popular Badge
        if (isPopular && !isActive)
           Positioned(
             top: -12,
             right: 24,
             child: Container(
               padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
               decoration: BoxDecoration(
                 color: color,
                 borderRadius: BorderRadius.circular(20),
               ),
               child: const Text('Most Popular', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
             ),
           ),
        
        // Active Plan Badge
        if (isActive)
           Positioned(
             top: -16,
             left: 0,
             right: 0,
             child: Center(
               child: Container(
                 padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
                 decoration: BoxDecoration(
                   color: Colors.green,
                   borderRadius: BorderRadius.circular(20),
                   boxShadow: [
                     BoxShadow(color: Colors.green.withOpacity(0.4), blurRadius: 8, offset: const Offset(0, 4)),
                   ]
                 ),
                 child: const Text('ACTIVE PLAN', style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
               ),
             ),
           ),
      ],
    );
  }
}
