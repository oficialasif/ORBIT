import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

class ProductPostShimmer extends StatelessWidget {
  const ProductPostShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      color: Colors.white,
      child: Shimmer.fromColors(
        baseColor: Colors.grey.shade300,
        highlightColor: Colors.grey.shade100,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // User Header
            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  // Avatar
                  Container(
                    width: 40,
                    height: 40,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 12),
                  // Name and Info
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 120,
                          height: 14,
                          color: Colors.white,
                        ),
                        const SizedBox(height: 6),
                        Container(
                          width: 80,
                          height: 12,
                          color: Colors.white,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Description Lines
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(width: double.infinity, height: 12, color: Colors.white),
                  const SizedBox(height: 6),
                  Container(width: 200, height: 12, color: Colors.white),
                  const SizedBox(height: 12),
                  // Price
                  Container(width: 100, height: 20, color: Colors.white),
                ],
              ),
            ),
            
            const SizedBox(height: 12),

            // Main Image
            Container(
              width: double.infinity,
              height: 300,
              color: Colors.white,
            ),
            
            const SizedBox(height: 12),
            
            // Actions
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(width: 60, height: 24, color: Colors.white),
                  Container(width: 60, height: 24, color: Colors.white),
                  Container(width: 60, height: 24, color: Colors.white),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
