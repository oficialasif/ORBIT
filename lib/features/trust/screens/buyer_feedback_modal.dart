import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';

class BuyerFeedbackModal extends StatefulWidget {
  const BuyerFeedbackModal({super.key});

  @override
  State<BuyerFeedbackModal> createState() => _BuyerFeedbackModalState();
}

class _BuyerFeedbackModalState extends State<BuyerFeedbackModal> {
  int _rating = 0;
  final Set<String> _selectedQualities = {};
  final TextEditingController _commentController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    
    final qualities = [
      {'id': 'responsive', 'label': l10n.qualityResponsive, 'icon': Icons.flash_on},
      {'id': 'honest', 'label': l10n.qualityHonest, 'icon': Icons.verified_user},
      {'id': 'friendly', 'label': l10n.qualityFriendly, 'icon': Icons.sentiment_satisfied_alt},
      {'id': 'professional', 'label': l10n.qualityProfessional, 'icon': Icons.work},
    ];

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Close Button
            Align(
              alignment: Alignment.topRight,
              child: GestureDetector(
                onTap: () => Navigator.pop(context),
                child: const Icon(Icons.close, color: Colors.grey),
              ),
            ),
            
            // Icon
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: AppColors.secondary,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(color: AppColors.secondary.withOpacity(0.3), blurRadius: 12, offset: const Offset(0, 6)),
                ],
              ),
              child: const Icon(Icons.star_rounded, color: Colors.white, size: 48),
            ),
            const SizedBox(height: 24),
            
            // Title
            Text(
              l10n.transactionComplete,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20, color: AppColors.textPrimary),
              textAlign: TextAlign.center,
            ),
             const SizedBox(height: 4),
            Text(
              l10n.shareExperience,
               style: const TextStyle(fontSize: 14, color: AppColors.textSecondary),
               textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            
            // Seller Info
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Stack(
                  children: [
                    const CircleAvatar(
                      radius: 24,
                      backgroundImage: NetworkImage("https://i.pravatar.cc/150?u=tanvir"),
                    ),
                    Positioned(
                       right: 0,
                       bottom: 0,
                       child: Container(
                         padding: const EdgeInsets.all(2),
                         decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                         child: const Icon(Icons.verified, color: AppColors.primary, size: 14),
                       ),
                    ),
                  ],
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Text('Tanvir Rahman', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                        const SizedBox(width: 4),
                        Icon(Icons.verified, size: 14, color: AppColors.primary),
                      ],
                    ),
                    const Text('Tanvir Rahman', style: TextStyle(fontSize: 12, color: Colors.grey)), // English sub for bilingual
                  ],
                ),
              ],
            ),
            const SizedBox(height: 16),
            
            // Product Info
            Container(
               padding: const EdgeInsets.all(12),
               decoration: BoxDecoration(
                 color: const Color(0xFFF9FAFB),
                 borderRadius: BorderRadius.circular(16),
               ),
               child: Row(
                 children: [
                   ClipRRect(
                     borderRadius: BorderRadius.circular(8),
                     child: Image.network(
                       'https://images.unsplash.com/photo-1510557880182-3d4d3cba35a5?ixlib=rb-1.2.1&auto=format&fit=crop&w=100&q=60',
                       width: 48, height: 48, fit: BoxFit.cover,
                     ),
                   ),
                   const SizedBox(width: 12),
                   Column(
                     crossAxisAlignment: CrossAxisAlignment.start,
                     children: [
                       const Text('আইফোন ১২ - ১২৮GB', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                       const SizedBox(height: 4),
                       Text('৳45,000', style: TextStyle(color: AppColors.engagement, fontWeight: FontWeight.bold, fontSize: 14)),
                     ],
                   ),
                 ],
               ),
            ),
            const SizedBox(height: 24),
            
            // Rating
            Text(l10n.rateSeller, style: const TextStyle(color: AppColors.textSecondary, fontSize: 14)),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(5, (index) {
                 return GestureDetector(
                   onTap: () => setState(() => _rating = index + 1),
                   child: Padding(
                     padding: const EdgeInsets.symmetric(horizontal: 4),
                     child: Icon(
                       index < _rating ? Icons.star_rounded : Icons.star_outline_rounded,
                       color: index < _rating ? AppColors.secondary : Colors.grey.shade300,
                       size: 40,
                     ),
                   ),
                 );
              }),
            ),
            const SizedBox(height: 24),
            
            // Comment
            Align(
              alignment: Alignment.centerLeft,
               child: Text(l10n.commentOptional, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _commentController,
              maxLines: 4,
              decoration: InputDecoration(
                hintText: l10n.commentHint,
                filled: true,
                fillColor: const Color(0xFFF9FAFB),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
                 contentPadding: const EdgeInsets.all(16),
              ),
            ),
            const SizedBox(height: 24),
            
            // Seller Qualities
            Text(l10n.sellerQualities, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: qualities.map((q) {
                 final isSelected = _selectedQualities.contains(q['id']);
                 return ActionChip(
                   label: Row(
                     mainAxisSize: MainAxisSize.min,
                     children: [
                       if (isSelected) ...[
                         Icon(q['icon'] as IconData, size: 14, color: AppColors.primary),
                         const SizedBox(width: 4),
                       ],
                       Text(q['label'] as String),
                     ],
                   ),
                   backgroundColor: isSelected ? const Color(0xFFE0F2F1) : const Color(0xFFF3F4F6),
                   labelStyle: TextStyle(
                     color: isSelected ? AppColors.primary : AppColors.textSecondary,
                     fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                     fontSize: 12,
                   ),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: BorderSide.none),
                   onPressed: () {
                     setState(() {
                       if (isSelected) {
                         _selectedQualities.remove(q['id']);
                       } else {
                         _selectedQualities.add(q['id'] as String);
                       }
                     });
                   },
                 );
              }).toList(),
            ),
            const SizedBox(height: 32),
            
            // Submit Button
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: () {
                   Navigator.pop(context);
                   ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Review Submitted!')));
                },
                child: Text(l10n.submitReview),
              ),
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(l10n.skipForNow, style: const TextStyle(color: AppColors.textSecondary)),
            ),
          ],
        ),
      ),
    );
  }
}
