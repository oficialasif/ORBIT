import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import '../models/category_model.dart';
import 'search_screen.dart';
import '../../selling_studio/repositories/product_repository.dart';

class CategoryExplorerScreen extends ConsumerStatefulWidget {
  const CategoryExplorerScreen({super.key});

  @override
  ConsumerState<CategoryExplorerScreen> createState() => _CategoryExplorerScreenState();
}

class _CategoryExplorerScreenState extends ConsumerState<CategoryExplorerScreen> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final l10n = AppLocalizations.of(context)!;
    final popularCategories = Category.getPopularCategories(l10n);
    final allCategories = Category.getAllCategories(l10n);
    
    // Fetch products to calculate counts
    final productsAsync = ref.watch(productsStreamProvider);
    
    // Calculate counts
    final Map<String, int> categoryCounts = {};
    
    productsAsync.whenData((products) {
      for (var product in products) {
        final catId = product.category.toLowerCase();
        categoryCounts[catId] = (categoryCounts[catId] ?? 0) + 1;
      }
    });

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: null,
        automaticallyImplyLeading: false,
        title: const Text(
          'ক্যাটাগরি • Categories', 
          style: TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.search, color: AppColors.textPrimary),
            onPressed: () {
               Navigator.push(context, MaterialPageRoute(builder: (_) => const SearchScreen()));
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 16),
            // Popular Section
            Text(
              l10n.popularCategories,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 12),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.5,
              ),
              itemCount: popularCategories.length,
              itemBuilder: (context, index) {
                final category = popularCategories[index];
                final count = category.effectiveIds.fold<int>(
                  0,
                  (sum, id) => sum + (categoryCounts[id] ?? 0),
                );
                
                return GestureDetector(
                   onTap: () {
                     Navigator.push(
                       context,
                       MaterialPageRoute(
                         builder: (_) => SearchScreen(
                           category: category.id,
                           categories: category.effectiveIds,
                         ),
                       ),
                     );
                   },
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: category.color,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Icon(category.icon, color: category.iconColor, size: 28),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.6),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                // Show "0" if none, or "100+" logic if desired. For now exact count.
                                count > 0 ? '$count posts' : 'No posts',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: category.iconColor,
                                ),
                              ),
                            ),
                          ],
                        ),
                        Column(
                           crossAxisAlignment: CrossAxisAlignment.start,
                           children: [
                               Text(
                                 category.nameBuilder(l10n),
                                 style: const TextStyle(
                                   fontWeight: FontWeight.bold,
                                   fontSize: 14,
                                   color: AppColors.textPrimary,
                                 ),
                                 maxLines: 1,
                                 overflow: TextOverflow.ellipsis,
                               ),
                               if (category.subtitle != null)
                                 Text(
                                   category.subtitle!,
                                   style: TextStyle(
                                     fontSize: 10,
                                     color: AppColors.textPrimary.withOpacity(0.6),
                                   ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                 ),
                           ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
            
            const SizedBox(height: 24),
            
            // All Categories
            Text(
              l10n.allCategories,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
                color: AppColors.textPrimary,
                ),
            ),
            const SizedBox(height: 12),
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: allCategories.length,
              separatorBuilder: (context, index) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final category = allCategories[index];
                final count = categoryCounts[category.id] ?? 0;
                
                return Container(
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey.shade200),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    leading: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: category.color,
                        borderRadius: BorderRadius.circular(8),
                      ),
                       child: Icon(category.icon, color: category.iconColor, size: 20),
                    ),
                    title: Text(
                       category.nameBuilder(l10n),
                       style: const TextStyle(
                         fontWeight: FontWeight.bold,
                         fontSize: 14,
                         color: AppColors.textPrimary,
                       ),
                    ),
                    subtitle: Text(
                       category.subtitle ?? '',
                       style: const TextStyle(
                         fontSize: 12,
                         color: AppColors.textSecondary,
                       ),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '$count',
                           style: const TextStyle(
                             color: AppColors.textSecondary,
                             fontSize: 12,
                           ),
                        ),
                        const SizedBox(width: 8),
                        const Icon(Icons.arrow_forward_ios, size: 14, color: AppColors.textSecondary),
                      ],
                    ),
                  onTap: () {
                       Navigator.push(
                         context,
                         MaterialPageRoute(builder: (_) => SearchScreen(category: category.id)),
                       );
                    },
                  ),
                );
              },
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}
