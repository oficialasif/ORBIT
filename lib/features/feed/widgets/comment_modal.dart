import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:orbit/core/constants/app_colors.dart';
import 'package:orbit/core/utils/app_error_handler.dart';
import 'package:orbit/core/widgets/app_error_view.dart';
import 'package:orbit/core/widgets/user_avatar.dart';
import 'package:orbit/features/auth/providers/user_provider.dart';
import 'package:orbit/features/feed/models/comment_model.dart';
import 'package:orbit/features/feed/models/notification_model.dart';
import 'package:orbit/features/feed/repositories/notification_repository.dart';
import 'package:orbit/features/selling_studio/repositories/product_repository.dart';
import 'package:uuid/uuid.dart';

class CommentModal extends ConsumerStatefulWidget {
  final String productId;
  final String postOwnerId;

  const CommentModal({
    super.key, 
    required this.productId,
    required this.postOwnerId,
  });

  @override
  ConsumerState<CommentModal> createState() => _CommentModalState();
}

class _CommentModalState extends ConsumerState<CommentModal> {
  final TextEditingController _commentController = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  final ScrollController _scrollController = ScrollController();
  
  // Reply State
  String? _replyingToCommentId;
  String? _replyingToUserName;
  String? _replyingToUserId; // To notify the person being replied to

  @override
  void dispose() {
    _commentController.dispose();
    _focusNode.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _startReply(CommentModel comment) {
    setState(() {
      // Keep thread nesting 1-level deep so replies to replies still render under the thread.
      _replyingToCommentId = comment.parentId ?? comment.id;
      _replyingToUserName = comment.userName;
      _replyingToUserId = comment.userId;
    });
    _focusNode.requestFocus();
  }

  void _cancelReply() {
    setState(() {
      _replyingToCommentId = null;
      _replyingToUserName = null;
      _replyingToUserId = null;
    });
    _focusNode.unfocus();
  }

  Future<void> _postComment() async {
    final userModel = ref.read(userProvider).value;
    final authUser = FirebaseAuth.instance.currentUser;
    final uid = userModel?.uid ?? authUser?.uid;
    if (uid == null) {
      AppErrorHandler.showError(
        context,
        const AppException(
          code: 'unauthenticated',
          enMessage: 'Please log in to comment.',
          bnMessage: 'মন্তব্য করতে অনুগ্রহ করে লগইন করুন।',
        ),
      );
      return;
    }

    final displayName = (userModel?.displayName?.trim().isNotEmpty ?? false)
        ? userModel!.displayName!
        : ((authUser?.displayName?.trim().isNotEmpty ?? false)
            ? authUser!.displayName!
            : 'User');
    final avatarUrl = userModel?.photoUrl ?? authUser?.photoURL ?? '';

    final text = _commentController.text.trim();
    if (text.isEmpty) return;

    final isReply = _replyingToCommentId != null;

    final comment = CommentModel(
      id: '', // Firestore generates this
      text: text,
      userId: uid,
      userName: displayName,
      userAvatarUrl: avatarUrl,
      timestamp: DateTime.now(),
      parentId: _replyingToCommentId,
      replyToUserName: _replyingToUserName,
    );

    _commentController.clear();
    _focusNode.unfocus();

    // Reset reply state but keep local variables for notification logic
    final replyUserId = _replyingToUserId;
    if (isReply) {
      _cancelReply();
    }

    try {
      await ref.read(productRepositoryProvider).addComment(widget.productId, comment);

      // Best-effort notifications (never fail the comment UX if notification fails)
      final notificationRepo = ref.read(notificationRepositoryProvider);
      if (widget.postOwnerId != uid) {
        try {
          await notificationRepo.sendNotification(
            widget.postOwnerId,
            NotificationModel(
              id: const Uuid().v4(),
              type: NotificationType.post,
              title: 'New Comment',
              body: '$displayName commented on your post.',
              createdAt: DateTime.now(),
              isRead: false,
              metadata: {'productId': widget.productId},
            ),
          );
        } catch (e) {
          debugPrint('Comment owner notification skipped: $e');
        }
      }

      if (isReply &&
          replyUserId != null &&
          replyUserId != uid &&
          replyUserId != widget.postOwnerId) {
        try {
          await notificationRepo.sendNotification(
            replyUserId,
            NotificationModel(
              id: const Uuid().v4(),
              type: NotificationType.post,
              title: 'New Reply',
              body: '$displayName replied to your comment.',
              createdAt: DateTime.now(),
              isRead: false,
              metadata: {'productId': widget.productId},
            ),
          );
        } catch (e) {
          debugPrint('Reply notification skipped: $e');
        }
      }

      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    } catch (e) {
      _commentController.text = text;
      if (mounted) {
        AppErrorHandler.showError(context, e);
      }
    }
  }

  Future<void> _toggleCommentLike(CommentModel comment) async {
    final uid = ref.read(userProvider).value?.uid ?? FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      AppErrorHandler.showError(
        context,
        const AppException(
          code: 'unauthenticated',
          enMessage: 'Please log in to react to comments.',
          bnMessage: 'রিঅ্যাক্ট করতে অনুগ্রহ করে লগইন করুন।',
        ),
      );
      return;
    }

    try {
      await ref
          .read(productRepositoryProvider)
          .toggleCommentLike(widget.productId, comment.id, uid);
    } catch (e) {
      if (mounted) {
        AppErrorHandler.showError(context, e);
      }
    }
  }
  
  String _timeAgo(DateTime d) {
    Duration diff = DateTime.now().difference(d);
     if (diff.inDays > 365) return "${(diff.inDays / 365).floor()}y";
     if (diff.inDays > 30) return "${(diff.inDays / 30).floor()}mo";
     if (diff.inDays > 7) return "${(diff.inDays / 7).floor()}w";
     if (diff.inDays > 0) return "${diff.inDays}d";
     if (diff.inHours > 0) return "${diff.inHours}h";
     if (diff.inMinutes > 0) return "${diff.inMinutes}m";
     return "Just now";
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.75,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (context, scrollController) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(20),
              topRight: Radius.circular(20),
            ),
          ),
          child: Column(
            children: [
              // Handle Bar
              Center(
                child: Container(
                  margin: const EdgeInsets.only(top: 12, bottom: 8),
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              
              const Padding(
                padding: EdgeInsets.only(bottom: 12),
                child: Text(
                  "Comments",
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
              ),
              const Divider(height: 1),

              // Comments List
              Expanded(
                child: StreamBuilder<List<CommentModel>>(
                  stream: ref.watch(productRepositoryProvider).getComments(widget.productId),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (snapshot.hasError) {
                      return AppErrorView(error: snapshot.error!);
                    }

                    final allComments = snapshot.data ?? [];
                    
                    if (allComments.isEmpty) {
                      return const Center(
                        child: Text(
                          "No comments yet.\nBe the first to say something!",
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.grey),
                        ),
                      );
                    }

                    // Organize into threads (simple 1-level nesting for display)
                    // We'll filter top-level comments and find their children
                    final topLevelComments = allComments.where((c) => c.parentId == null).toList();
                    // Sort by timestamp if needed, currently repo sorts descending but usually comments are ascending (oldest first)
                    // Let's re-sort to Oldest -> Newest for chat style reading? 
                    // Facebook usually does "relevant" or "newest". Let's stick to repo order (descending) or reverse it.
                    // Usually comments are read top-down oldest-first.
                    // If repo returns descending, list.reversed
                    
                    // Actually, let's just render flat list but check parentIds?
                    // No, users want to see replies UNDER the comment.
                    // Mapping: Parent -> Children
                    final Map<String, List<CommentModel>> repliesMap = {};
                    for (var c in allComments) {
                      if (c.parentId != null) {
                         repliesMap.putIfAbsent(c.parentId!, () => []).add(c);
                      }
                    }
                    // Sort replies oldest first?
                    // topLevelComments.sort((a,b) => a.timestamp.compareTo(b.timestamp)); 

                    return ListView.builder(
                      controller: scrollController,
                      padding: const EdgeInsets.all(16),
                      itemCount: topLevelComments.length,
                      itemBuilder: (context, index) {
                        final comment = topLevelComments[index];
                        final replies = repliesMap[comment.id] ?? [];
                        
                         // Sort replies oldest to newest to read naturally
                         replies.sort((a,b) => a.timestamp.compareTo(b.timestamp));

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildCommentItem(comment, isReply: false),
                            ...replies.map((r) => _buildCommentItem(r, isReply: true)),
                          ],
                        );
                      },
                    );
                  },
                ),
              ),

              // Reply Context Banner
              if (_replyingToUserName != null)
                Container(
                  color: Colors.grey.shade100,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(
                     mainAxisAlignment: MainAxisAlignment.spaceBetween,
                     children: [
                       Text("Replying to $_replyingToUserName", style: const TextStyle(color: Colors.grey)),
                       GestureDetector(
                         onTap: _cancelReply,
                         child: const Icon(Icons.close, size: 16, color: Colors.grey),
                       ),
                     ],
                  ),
                ),

              // Input Area
              Container(
                padding: EdgeInsets.fromLTRB(
                  16, 
                  12, 
                  16, 
                  12 + MediaQuery.of(context).viewInsets.bottom
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border(top: BorderSide(color: Colors.grey.shade200)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _commentController,
                        focusNode: _focusNode,
                        decoration: InputDecoration(
                          hintText: _replyingToUserName != null ? "Reply..." : "Write a comment...",
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                          filled: true,
                          fillColor: Colors.grey.shade100,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(24),
                            borderSide: BorderSide.none,
                          ),
                        ),
                        minLines: 1,
                        maxLines: 4,
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      onPressed: _postComment,
                      icon: const Icon(Icons.send_rounded),
                      color: AppColors.primary,
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildCommentItem(CommentModel comment, {required bool isReply}) {
    final currentUid =
        ref.watch(userProvider).value?.uid ?? FirebaseAuth.instance.currentUser?.uid;
    final isLiked = comment.isLikedBy(currentUid);

    return Padding(
      padding: EdgeInsets.only(bottom: 12, left: isReply ? 48.0 : 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          UserAvatar(
            imageUrl: comment.userAvatarUrl,
            radius: isReply ? 14 : 18,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Bubble
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        comment.userName,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                      ),
                      if (isReply && (comment.replyToUserName?.isNotEmpty ?? false))
                        Text(
                          '@${comment.replyToUserName}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      Text(
                        comment.text,
                        style: const TextStyle(fontSize: 14, color: Colors.black87),
                      ),
                    ],
                  ),
                ),

                // Meta Row (Time, Like, Reply)
                Padding(
                  padding: const EdgeInsets.only(left: 12, top: 4),
                  child: Row(
                    children: [
                      Text(
                        _timeAgo(comment.timestamp),
                        style: const TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                      const SizedBox(width: 16),
                      GestureDetector(
                        onTap: () => _toggleCommentLike(comment),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              isLiked ? Icons.favorite : Icons.favorite_border,
                              size: 14,
                              color: isLiked ? Colors.red : Colors.grey,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              comment.likes > 0 ? 'Like (${comment.likes})' : 'Like',
                              style: TextStyle(
                                fontSize: 12,
                                color: isLiked ? Colors.red : Colors.grey,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 16),
                      GestureDetector(
                        onTap: () => _startReply(comment),
                        child: const Text(
                          "Reply",
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
