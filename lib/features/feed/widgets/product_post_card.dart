import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/app_error_handler.dart';
import '../models/product_post.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import '../../selling_studio/screens/product_detail_screen.dart';
import '../../auth/providers/user_provider.dart';
import '../../selling_studio/repositories/product_repository.dart';
import 'package:share_plus/share_plus.dart';
import '../../../../core/widgets/user_avatar.dart';

import '../../selling_studio/screens/create_listing_screen.dart' as import_create;
import 'package:uuid/uuid.dart';
import '../../admin/models/report_model.dart';
import '../../admin/repositories/report_repository.dart';
import 'comment_modal.dart';

class ProductPostCard extends StatefulWidget {
  final ProductPost post;

  const ProductPostCard({super.key, required this.post});

  @override
  State<ProductPostCard> createState() => _ProductPostCardState();
}

class _ProductPostCardState extends State<ProductPostCard> {
  int _currentImageIndex = 0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final post = widget.post;
    
    return Container(
        margin: const EdgeInsets.only(bottom: 16),
        color: Colors.white,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Clickable Body (Images/Info)
            GestureDetector(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => ProductDetailScreen(product: post)),
                );
              },
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                   // Boosted Header
                   if (post.isBoosted)
                     Container(
                       width: double.infinity,
                       padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                       color: AppColors.secondary,
                       child: Row(
                         children: [
                            const Icon(Icons.bolt, color: Colors.white, size: 16),
                            const SizedBox(width: 8),
                            Text(
                              l10n.boostedPost,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                         ],
                       ),
                     ),
                     
                    // User Header
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          UserAvatar(
                            imageUrl: post.userAvatarUrl,
                            radius: 20,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      post.userName,
                                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.textPrimary),
                                    ),
                                    if (post.isVerified) ...[
                                      const SizedBox(width: 4),
                                      const Icon(Icons.verified, size: 14, color: AppColors.primary),
                                    ],
                                  ],
                                ),
                                Text(
                                  '${post.location} • ${post.timeAgo}',
                                  style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                                ),
                              ],
                            ),
                          ),
                          Consumer(
                            builder: (context, ref, _) {
                              final user = ref.watch(userProvider).value;
                              final isOwner = user?.uid == post.userId;
                              
                              return PopupMenuButton<String>(
                                onSelected: (value) async {
                                  if (value == 'edit') {
                                    Navigator.push(
                                      context, 
                                      MaterialPageRoute(builder: (_) => import_create.CreateListingScreen(editProduct: post)),
                                    );
                                  } else if (value == 'delete') {
                                     final confirm = await showDialog<bool>(
                                       context: context,
                                       builder: (context) => AlertDialog(
                                         title: const Text('Delete Post?'),
                                         content: const Text('Are you sure you want to delete this post?'),
                                         actions: [
                                           TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
                                           TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete', style: TextStyle(color: Colors.red))),
                                         ],
                                       ),
                                     );
                                     if (confirm == true && user != null) {
                                       try {
                                         await ref.read(productRepositoryProvider).deleteProduct(post.id, user.uid);
                                         if (context.mounted) {
                                           AppErrorHandler.showSuccess(context, 'Post deleted');
                                         }
                                       } catch (e) {
                                         if (context.mounted) {
                                           AppErrorHandler.showError(context, e);
                                         }
                                       }
                                     }
                                  } else if (value == 'hide') {
                                     if (user == null) {
                                       AppErrorHandler.showError(
                                         context,
                                         const AppException(
                                           enMessage: 'Please log in to hide posts.',
                                           bnMessage: 'পোস্ট লুকাতে অনুগ্রহ করে লগইন করুন।',
                                         ),
                                       );
                                       return;
                                     }
                                     try {
                                       await ref.read(productRepositoryProvider).hidePost(post.id, user.uid);
                                       if (context.mounted) {
                                         AppErrorHandler.showSuccess(context, 'Post hidden');
                                       }
                                     } catch (e) {
                                       if (context.mounted) {
                                         AppErrorHandler.showError(context, e);
                                       }
                                     }
                                  } else if (value == 'report') {
                                    final reason = await showDialog<String>(
                                      context: context,
                                      builder: (context) => _ReportDialog(),
                                    );
                                    
                                    if (reason != null && user != null) {
                                      try {
                                        final report = ReportModel(
                                          id: const Uuid().v4(),
                                          reporterId: user.uid,
                                          reportedUserId: post.userId,
                                          productId: post.id,
                                          reason: reason,
                                          timestamp: DateTime.now(),
                                        );
                                        await ref.read(reportRepositoryProvider).submitReport(report);
                                        if (context.mounted) {
                                          AppErrorHandler.showSuccess(context, 'Report submitted. Thank you.');
                                        }
                                      } catch (e) {
                                        if (context.mounted) {
                                          AppErrorHandler.showError(context, e);
                                        }
                                      }
                                    }
                                  }
                                },
                                itemBuilder: (context) {
                                  if (isOwner) {
                                    return [
                                      const PopupMenuItem(value: 'edit', child: Row(children: [Icon(Icons.edit, size: 20), SizedBox(width: 8), Text('Edit Post')])),
                                      const PopupMenuItem(value: 'delete', child: Row(children: [Icon(Icons.delete, color: Colors.red, size: 20), SizedBox(width: 8), Text('Delete Post', style: TextStyle(color: Colors.red))])),
                                    ];
                                  } else {
                                    return [
                                      const PopupMenuItem(value: 'hide', child: Row(children: [Icon(Icons.visibility_off, size: 20), SizedBox(width: 8), Text('Not Interested')])),
                                      const PopupMenuItem(value: 'report', child: Row(children: [Icon(Icons.flag, color: Colors.orange, size: 20), SizedBox(width: 8), Text('Report to Admin')])),
                                    ];
                                  }
                                },
                                icon: const Icon(Icons.more_horiz, color: AppColors.textSecondary),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                    
                    // Description
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            post.description,
                            style: const TextStyle(fontSize: 14, color: AppColors.textPrimary, height: 1.4),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            post.formattedPrice,
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.engagement),
                          ),
                        ],
                      ),
                    ),
                    
                    const SizedBox(height: 12),
                    
                    // Image Carousel
                    Stack(
                      alignment: Alignment.bottomCenter,
                      children: [
                        SizedBox(
                          height: 300,
                          child: PageView.builder(
                            itemCount: post.images.isEmpty ? 1 : post.images.length,
                            onPageChanged: (index) {
                              setState(() {
                                _currentImageIndex = index;
                              });
                            },
                            itemBuilder: (context, index) {
                              // Fallback if no images
                              if (post.images.isEmpty) {
                                return Container(
                                  color: Colors.grey.shade100,
                                  child: const Icon(Icons.image_not_supported, size: 50, color: Colors.grey),
                                );
                              }
                              
                              return Hero(
                                tag: 'product_${post.id}_image_$index',
                                child: CachedNetworkImage(
                                  imageUrl: post.images[index],
                                  fit: BoxFit.cover,
                                  placeholder: (context, url) => Container(
                                    color: Colors.grey.shade100,
                                    child: const Center(child: CircularProgressIndicator()),
                                  ),
                                  errorWidget: (context, url, error) => Container(
                                    color: Colors.grey.shade100,
                                    child: const Icon(Icons.error),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        // Indicators
                        if (post.images.length > 1)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: List.generate(post.images.length, (index) {
                                return Container(
                                  width: 8,
                                  height: 8,
                                  margin: const EdgeInsets.symmetric(horizontal: 4),
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: _currentImageIndex == index 
                                      ? Colors.white 
                                      : Colors.white.withOpacity(0.5),
                                  ),
                                );
                              }),
                            ),
                          ),
                      ],
                    ),
                ],
              ),
            ),

            
            // Actions (Outside GestureDetector)
            Consumer(
              builder: (context, ref, _) {
                final user = ref.watch(userProvider).value;
                final currentUid = user?.uid ?? FirebaseAuth.instance.currentUser?.uid;
                final isLiked = post.isLikedBy(currentUid);

                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _ActionButton(
                        icon: isLiked ? Icons.favorite : Icons.favorite_border,
                        label: l10n.like,
                        count: post.likes > 0 ? '${post.likes}' : null,
                        color: isLiked ? Colors.red : null,
                        onTap: () async {
                           if (currentUid == null) {
                             AppErrorHandler.showError(
                               context,
                               const AppException(
                                 enMessage: 'Please log in to like products.',
                                 bnMessage: 'পণ্য পছন্দ করতে অনুগ্রহ করে লগইন করুন।',
                               ),
                             );
                             return;
                           }
                           try {
                             await ref.read(productRepositoryProvider).toggleLike(post.id, currentUid);
                           } catch (e) {
                             if (context.mounted) {
                               AppErrorHandler.showError(context, e);
                             }
                           }
                        },
                      ),
                      _ActionButton(
                        icon: Icons.chat_bubble_outline,
                        label: l10n.comment,
                        count: post.comments > 0 ? '${post.comments}' : null,
                        onTap: () async {
                          // Use CommentModal instead of navigating
                        await showModalBottomSheet(
                          context: context,
                          isScrollControlled: true,
                          backgroundColor: Colors.transparent,
                          builder: (context) => CommentModal(
                            productId: post.id,
                            postOwnerId: post.userId,
                          ),
                        );
                        },
                      ),
                      _ActionButton(
                        icon: Icons.share_outlined,
                        label: l10n.share,
                        onTap: () {
                           Share.share('${post.title} - Check it out on Orbit! ৳${post.price}');
                        },
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      );
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? count;
  final Color? color;
  final VoidCallback? onTap;

  const _ActionButton({
    required this.icon,
    required this.label,
    this.count,
    this.color,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
        child: Row(
          children: [
            Icon(icon, size: 20, color: color ?? AppColors.textSecondary),
            const SizedBox(width: 8),
            Text(
              count != null ? '$label ($count)' : label,
              style: TextStyle(
                color: color ?? AppColors.textSecondary,
                 fontWeight: FontWeight.w600,
                 fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }
}


class _ReportDialog extends StatefulWidget {
  @override
  State<_ReportDialog> createState() => _ReportDialogState();
}

class _ReportDialogState extends State<_ReportDialog> {
  String? _selectedReason;
  final List<String> _reasons = [
    'Fake details',
    'Inappropriate content',
    'Spam or scam',
    'Other',
  ];

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Report Post'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: _reasons.map((r) => RadioListTile<String>(
            title: Text(r),
            value: r,
            groupValue: _selectedReason,
            onChanged: (val) => setState(() => _selectedReason = val),
          )).toList(),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        ElevatedButton(
          onPressed: _selectedReason == null ? null : () => Navigator.pop(context, _selectedReason),
          child: const Text('Report'),
        ),
      ],
    );
  }
}
