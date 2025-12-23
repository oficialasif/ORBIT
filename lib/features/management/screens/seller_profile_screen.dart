import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../auth/providers/user_provider.dart';
import '../../../../core/widgets/user_avatar.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import '../repositories/review_repository.dart';
import '../models/review_model.dart';

// ReviewModel imported from models/review_model.dart

class SellerProfileScreen extends ConsumerWidget {
  final String userId;
  final String? userName; // Fallback if user not fetched yet
  final String? userAvatar; 

  const SellerProfileScreen({super.key, required this.userId, this.userName, this.userAvatar});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // In a real app, we would fetch the FULL user profile here using a provider
    // For now, we reuse the basic user provider if it's "me", or rely on passed params + maybe a future fetch.
    // Assuming passed params are enough for headers, but ideally we fetch.
    final userAsync = ref.watch(userByIdProvider(userId)); 
    // We reuse the existing userByIdProvider mentioned in ProductDetail logic.

    return userAsync.when(
      data: (user) {
        if (user == null) return const Scaffold(body: Center(child: Text("User not found")));

        return Scaffold(
          backgroundColor: const Color(0xFFF8F9FA),
          appBar: AppBar(
            title: Text(user.displayName ?? 'Seller Profile', style: const TextStyle(color: Colors.black)),
            backgroundColor: Colors.white,
            elevation: 0,
            iconTheme: const IconThemeData(color: Colors.black),
          ),
          body: SingleChildScrollView(
             child: Column(
               children: [
                 // Header Profile Card
                 Container(
                   margin: const EdgeInsets.all(16),
                   decoration: BoxDecoration(
                     color: Colors.white,
                     borderRadius: BorderRadius.circular(20),
                     boxShadow: [BoxShadow(color: Colors.grey.withOpacity(0.1), blurRadius: 10, offset: const Offset(0, 5))],
                   ),
                   child: Column(
                     children: [
                       // Cover / Top
                       Stack(
                         alignment: Alignment.center,
                         clipBehavior: Clip.none,
                         children: [
                            Container(
                              height: 100,
                              decoration: const BoxDecoration(
                                gradient: LinearGradient(colors: [Color(0xFF006A4E), Color(0xFF004D40)]),
                                borderRadius: BorderRadius.only(topLeft: Radius.circular(20), topRight: Radius.circular(20)),
                              ),
                            ),
                            Positioned(
                              top: 60,
                              child: Container(
                                padding: const EdgeInsets.all(4),
                                decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                                child: UserAvatar(imageUrl: user.photoUrl, radius: 40),
                              ),
                            ),
                         ],
                       ),
                       const SizedBox(height: 50), // Spacer for Avatar
                       
                       // Name & Verification
                       Row(
                         mainAxisAlignment: MainAxisAlignment.center,
                         children: [
                           Text(user.displayName ?? 'Unknown', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20)),
                           if (user.isVerified) ...[
                             const SizedBox(width: 4),
                             const Icon(Icons.verified, color: AppColors.secondary, size: 20),
                           ]
                         ],
                       ),
                       const SizedBox(height: 4),
                       Text('Member since 2024', style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
                       const SizedBox(height: 24),
                       
                       // Stats Row
                       Row(
                         mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                         children: [
                            _ProfileStat(label: 'Sold', value: user.stats.sold.toString()),
                            Container(width: 1, height: 30, color: Colors.grey.shade300),
                            _ProfileStat(label: 'Active', value: user.stats.posts.toString()), 
                            Container(width: 1, height: 30, color: Colors.grey.shade300),
                            _ProfileStat(label: 'Rating', value: user.stats.rating.toString(), isStar: true),
                         ],
                       ),
                       const SizedBox(height: 24),
                       
                       // Action Buttons
                       Padding(
                         padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 0),
                         child: Row(
                           children: [
                             Expanded(
                               child: OutlinedButton(
                                 onPressed: () {
                                   // Already likely chatting or came from chat
                                   // Or share profile
                                 }, 
                                 style: OutlinedButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                                 child: const Text('Share Profile')
                               ),
                             ),
                             const SizedBox(width: 12),
                             Expanded(
                               child: ElevatedButton(
                                 onPressed: () => _showRatingModal(context, user.displayName ?? 'Seller'),
                                 style: ElevatedButton.styleFrom(
                                   backgroundColor: AppColors.primary,
                                   shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                 ),
                                 child: const Text('Write Review', style: TextStyle(color: Colors.white)),
                               ),
                             ),
                           ],
                         ),
                       ),
                       const SizedBox(height: 24),
                     ],
                   ),
                 ),
                 
                 // Reviews Section
                 Padding(
                   padding: const EdgeInsets.symmetric(horizontal: 20),
                   child: Row(
                     children: [
                       const Icon(Icons.star, color: Colors.amber),
                       const SizedBox(width: 8),
                       Text('Reviews (${user.stats.reviewCount})', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                     ],
                   ),
                 ),
                 const SizedBox(height: 12),
                 
                 // Real Review List
                 Consumer(
                    builder: (context, ref, _) {
                       final reviewsStream = ref.watch(reviewRepositoryProvider).getReviews(userId);
                       return StreamBuilder<List<ReviewModel>>(
                         stream: reviewsStream,
                         builder: (context, snapshot) {
                            if (snapshot.connectionState == ConnectionState.waiting) {
                              return const Center(child: CircularProgressIndicator());
                            }
                            final reviews = snapshot.data ?? [];
                            if (reviews.isEmpty) {
                               return const Padding(
                                 padding: EdgeInsets.all(16.0),
                                 child: Center(child: Text("No reviews yet. Be the first!")),
                               );
                            }
                            return ListView.builder(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              padding: const EdgeInsets.symmetric(horizontal: 16),
                              itemCount: reviews.length,
                              itemBuilder: (context, index) {
                                 return _ReviewCard(review: reviews[index]);
                              },
                            );
                         },
                       );
                    },
                 ),
                 
                 const SizedBox(height: 40),
               ],
             ),
          ),
        );
      },
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (_,__) => Scaffold(appBar: AppBar(), body: const Center(child: Text("Failed to load profile"))),
    );
  }

  void _showRatingModal(BuildContext context, String name) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => _RatingModal(sellerName: name, sellerId: userId),
    );
  }
}

class _ProfileStat extends StatelessWidget {
  final String label;
  final String value;
  final bool isStar;
  const _ProfileStat({required this.label, required this.value, this.isStar = false});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
         Row(
           crossAxisAlignment: CrossAxisAlignment.end,
           children: [
             Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20)),
             if (isStar) const Icon(Icons.star, color: Colors.amber, size: 18),
           ],
         ),
         Text(label, style: const TextStyle(color: Colors.grey, fontSize: 12)),
      ],
    );
  }
}

class _ReviewCard extends StatelessWidget {
  final ReviewModel review;
  const _ReviewCard({required this.review});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
           Row(
             children: [
               UserAvatar(imageUrl: review.reviewerAvatarUrl, radius: 16),
               const SizedBox(width: 8),
               Text(review.reviewerName, style: const TextStyle(fontWeight: FontWeight.bold)),
               const Spacer(),
               Row(children: List.generate(5, (i) => Icon(
                 i < review.rating ? Icons.star : Icons.star_border, 
                 size: 14, 
                 color: i < review.rating ? Colors.amber : Colors.grey
               ))),
             ],
           ),
           const SizedBox(height: 8),
           Text(review.comment, style: const TextStyle(color: AppColors.textPrimary)),
           const SizedBox(height: 4),
           Text("${review.timestamp.day}/${review.timestamp.month}/${review.timestamp.year}", style: TextStyle(color: Colors.grey.shade400, fontSize: 10)),
        ],
      ),
    );
  }
}

class _RatingModal extends StatefulWidget {
  final String sellerName;
  final String sellerId;
  const _RatingModal({required this.sellerName, required this.sellerId});

  @override
  State<_RatingModal> createState() => _RatingModalState();
}

class _RatingModalState extends State<_RatingModal> {
  double _rating = 5.0;
  final _commentController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom, left: 24, right: 24, top: 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
           Text('Rate ${widget.sellerName}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
           const SizedBox(height: 16),
           Center(
             child: Row(
               mainAxisAlignment: MainAxisAlignment.center,
               children: List.generate(5, (index) {
                 return IconButton(
                   onPressed: () => setState(() => _rating = index + 1.0),
                   icon: Icon(
                     index < _rating ? Icons.star : Icons.star_border,
                     color: Colors.amber,
                     size: 40,
                   ),
                 );
               }),
             ),
           ),
           const SizedBox(height: 16),
           TextField(
             controller: _commentController,
             decoration: InputDecoration(
               hintText: 'Share your experience...',
               border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
               filled: true,
               fillColor: Colors.grey.shade50,
             ),
             maxLines: 3,
           ),
           const SizedBox(height: 24),
           SizedBox(
             width: double.infinity,
             child: Consumer(
               builder: (context, ref, _) {
                 return ElevatedButton(
                   onPressed: () async {
                      if (_commentController.text.isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please write a comment')));
                        return;
                      }
                      
                      final currentUser = ref.read(userProvider).value;
                      if (currentUser == null) {
                         ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please login to review')));
                         return;
                      }

                      if (currentUser.uid == widget.sellerId) {
                         ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Cannot review yourself')));
                         return;
                      }

                      final review = ReviewModel(
                         id: '',
                         reviewerId: currentUser.uid,
                         reviewerName: currentUser.displayName ?? 'Anonymous',
                         reviewerAvatarUrl: currentUser.photoUrl ?? '',
                         rating: _rating,
                         comment: _commentController.text.trim(),
                         timestamp: DateTime.now(),
                      );

                      try {
                        await ref.read(reviewRepositoryProvider).addReview(widget.sellerId, review);
                        if (context.mounted) {
                           Navigator.pop(context);
                           ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Review submitted!')));
                        }
                      } catch (e) {
                        if (context.mounted) {
                           ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed: $e')));
                        }
                      }
                   },
                   style: ElevatedButton.styleFrom(
                     backgroundColor: AppColors.primary,
                     padding: const EdgeInsets.symmetric(vertical: 16),
                     shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                   ),
                   child: const Text('Submit Review', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                 );
               }
             ),
           ),
           const SizedBox(height: 24),
        ],
      ),
    );
  }
}
