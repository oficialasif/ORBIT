import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

class NotificationShimmer extends StatelessWidget {
  const NotificationShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Shimmer.fromColors(
        baseColor: Colors.grey.shade300,
        highlightColor: Colors.grey.shade100,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Icon Placeholder
            Container(
              width: 40,
              height: 40,
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                   // Title Line
                   Container(
                     width: 150,
                     height: 14,
                     color: Colors.white,
                   ),
                   const SizedBox(height: 8),
                   // Body Line 1
                   Container(
                     width: double.infinity,
                     height: 12,
                     color: Colors.white,
                   ),
                   const SizedBox(height: 4),
                   // Body Line 2
                   Container(
                     width: 200,
                     height: 12,
                     color: Colors.white,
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
