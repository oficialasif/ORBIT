import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../models/product_post.dart';
import '../widgets/product_post_card.dart';
import '../widgets/product_post_shimmer.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';

import '../../selling_studio/repositories/product_repository.dart';
import '../../stories/repositories/story_repository.dart';
import '../../stories/screens/create_story_screen.dart';
import '../../stories/screens/story_view_screen.dart';
import '../../auth/providers/user_provider.dart';
import 'search_screen.dart';
import 'notification_screen.dart';

import 'package:orbit/core/widgets/user_avatar.dart';
import 'package:orbit/core/widgets/app_error_view.dart';

class HomeScreen extends ConsumerStatefulWidget {
  final ScrollController? scrollController;
  const HomeScreen({super.key, this.scrollController});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> with AutomaticKeepAliveClientMixin {
  List<String> _shuffledIds = [];

  @override
  bool get wantKeepAlive => true;

  Future<void> _handleRefresh() async {
    ref.read(feedLimitProvider.notifier).reset();
    final products = ref.read(productsStreamProvider).value;
    if (products != null) {
      setState(() {
        _shuffledIds = products.map((p) => p.id).toList()..shuffle();
      });
    }
    await Future.delayed(const Duration(milliseconds: 600));
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final l10n = AppLocalizations.of(context)!;
    
    // Listen for data updates to handle initial load and new posts
    ref.listen<AsyncValue<List<ProductPost>>>(productsStreamProvider, (previous, next) {
      next.whenData((products) {
        if (_shuffledIds.isEmpty && products.isNotEmpty) {
          // Initial Shuffle
          setState(() {
            _shuffledIds = products.map((p) => p.id).toList()..shuffle();
          });
        } else if (_shuffledIds.isNotEmpty) {
          // Check for new posts not in shuffle list (e.g. created just now)
          final currentIds = _shuffledIds.toSet();
          final newIds = products.where((p) => !currentIds.contains(p.id)).map((p) => p.id).toList();
          
          if (newIds.isNotEmpty) {
            setState(() {
              // Prepend new posts so they appear at top
              _shuffledIds.insertAll(0, newIds);
            });
          }
        }
      });
    });

    return Scaffold(
      backgroundColor: const Color(0xFFF3F4F6),
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: Colors.white,
        elevation: 0,
        title: Row(
          children: [
             Container(
                padding: const EdgeInsets.all(4),
                decoration: const BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.share_location_rounded, color: Colors.white, size: 16),
             ),
             const SizedBox(width: 8),
             const Text(
               'Orbit',
               style: TextStyle(
                 color: AppColors.primary,
                 fontWeight: FontWeight.bold,
                 fontSize: 22,
               ),
             ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const SearchScreen()),
              );
            },
             icon: const Icon(Icons.search_rounded, color: AppColors.textPrimary),
          ),
          IconButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const NotificationScreen()),
              );
            },
            icon: const Icon(Icons.notifications_none_rounded, color: AppColors.textPrimary),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _handleRefresh,
        color: AppColors.primary,
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          controller: widget.scrollController,
          slivers: [
            // Boost Credit Bar
            SliverToBoxAdapter(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                color: AppColors.secondary,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.bolt, color: Colors.white, size: 20),
                        const SizedBox(width: 8),
                        Text(
                          l10n.yourBoostCredits,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        ref.watch(userProvider).value?.boostCredits.toString() ?? '0',
                        style: const TextStyle(
                          color: AppColors.secondary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            
            // Stories
            SliverToBoxAdapter(
              child: Container(
                height: 100,
                color: Colors.white,
                margin: const EdgeInsets.only(bottom: 8),
                child: Consumer(
                  builder: (context, ref, child) {
                    final storiesAsync = ref.watch(storiesStreamProvider);
                    
                    return ListView.builder(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                      itemCount: (storiesAsync.asData?.value.length ?? 0) + 1,
                      itemBuilder: (context, index) {
                         if (index == 0) {
                           // Add Story Button
                           return GestureDetector(
                             onTap: () {
                               Navigator.push(
                                 context,
                                 MaterialPageRoute(builder: (context) => const CreateStoryScreen()),
                               );
                             },
                             child: Padding(
                               padding: const EdgeInsets.only(right: 16),
                               child: Column(
                                 children: [
                                   Container(
                                     width: 50, height: 50,
                                     decoration: BoxDecoration(
                                       color: AppColors.primary.withOpacity(0.1),
                                       shape: BoxShape.circle,
                                       border: Border.all(color: AppColors.primary, width: 2),
                                     ),
                                     child: const Icon(Icons.add, color: AppColors.primary),
                                   ),
                                   const SizedBox(height: 4),
                                   const Text("Add", style: TextStyle(fontSize: 10)),
                                 ],
                               ),
                             ),
                           );
                         }
                         
                         // Story Items
                         final story = storiesAsync.asData?.value[index - 1];
                         if (story == null) return const SizedBox.shrink();

                         return GestureDetector(
                           onTap: () {
                             Navigator.push(
                               context,
                               MaterialPageRoute(builder: (context) => StoryViewScreen(story: story)),
                             );
                           },
                           child: Padding(
                             padding: const EdgeInsets.only(right: 16),
                             child: Column(
                               children: [
                                 Container(
                                   width: 50, height: 50,
                                   padding: const EdgeInsets.all(2),
                                   decoration: BoxDecoration(
                                     shape: BoxShape.circle,
                                     border: Border.all(color: AppColors.secondary, width: 2),
                                   ),
                                   child: ClipOval(
                                     child: UserAvatar(
                                       imageUrl: story.userPhotoUrl,
                                       radius: 25,
                                     ),
                                   ),
                                 ),
                                 const SizedBox(height: 4),
                                 Text(
                                   story.userDisplayName.split(' ').first, 
                                   style: const TextStyle(fontSize: 10),
                                   overflow: TextOverflow.ellipsis,
                                 ),
                               ],
                             ),
                           ),
                         );
                      },
                    );
                  },
                ),
              ),
            ),
            
            // Feed
            ref.watch(productsStreamProvider).when(
              data: (products) {
                if (products.isEmpty) {
                  return const SliverToBoxAdapter(
                    child: Center(child: Padding(
                      padding: EdgeInsets.all(32.0),
                      child: Text('No products yet. Be the first to sell!'),
                    )),
                  );
                }
                
                // Map logical IDs to actual products to respect shuffle order
                final productMap = {for (var p in products) p.id: p};
                
                // Filter out IDs that might have been deleted from the source
                final displayIds = _shuffledIds.where((id) => productMap.containsKey(id)).toList();
                
                // If shuffle list isn't ready (first frame before listen fires), show default order
                final finalProducts = displayIds.isEmpty && products.isNotEmpty 
                    ? products 
                    : displayIds.map((id) => productMap[id]!).toList();

                return SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      if (index == finalProducts.length) {
                        final currentLimit = ref.watch(feedLimitProvider);
                        if (products.length < currentLimit) {
                          return const SizedBox(height: 24);
                        }
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
                          child: OutlinedButton.icon(
                            onPressed: () => ref.read(feedLimitProvider.notifier).loadMore(),
                            icon: const Icon(Icons.expand_more, color: AppColors.primary),
                            label: const Text('Load More Products', style: TextStyle(color: AppColors.primary)),
                          ),
                        );
                      }
                      final post = finalProducts[index];
                      return ProductPostCard(post: post);
                    },
                    childCount: finalProducts.length + 1,
                  ),
                );
              },
              error: (err, stack) => SliverToBoxAdapter(
                child: AppErrorView(
                  error: err,
                  onRetry: () => ref.invalidate(productsStreamProvider),
                ),
              ),
              loading: () => SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) => const ProductPostShimmer(),
                  childCount: 3,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
