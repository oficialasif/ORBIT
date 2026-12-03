import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/app_error_handler.dart';
import '../../../../core/widgets/app_error_view.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import '../models/chat_message.dart';
import '../repositories/chat_repository.dart';
import '../../auth/providers/user_provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../trust/screens/buyer_feedback_modal.dart';
import '../../selling_studio/repositories/product_repository.dart';
import '../../management/screens/seller_profile_screen.dart';

final chatMessagesStreamProvider = StreamProvider.autoDispose.family<List<ChatMessage>, String>((ref, chatId) {
  final repository = ref.watch(chatRepositoryProvider);
  final user = ref.watch(userProvider).value;
  return repository.getMessages(chatId).map((messages) {
    // Calculate isMe
    if (user == null) return messages;
    return messages.map((m) => ChatMessage(
      id: m.id,
      text: m.text,
      senderId: m.senderId,
      isMe: m.senderId == user.uid,
      time: m.time,
      type: m.type,
      timestamp: m.timestamp,
    )).toList();
  });
});

class ChatScreen extends ConsumerStatefulWidget {
  final String chatId;
  final String otherUserId;
  final String otherUserName;
  final String otherUserAvatar;
  final String? productId; // Changed to optional ID
  final String productName;
  final String productPrice;
  final String productImageUrl;

  const ChatScreen({
    super.key,
    required this.chatId,
    this.otherUserId = '',
    required this.otherUserName,
    required this.otherUserAvatar,
    this.productId,
    this.productName = '',
    this.productPrice = '',
    this.productImageUrl = '',
  });

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final TextEditingController _messageController = TextEditingController();

  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;

    final uid = ref.read(userProvider).value?.uid ?? FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      AppErrorHandler.showError(
        context,
        const AppException(
          code: 'unauthenticated',
          enMessage: 'Please log in to send messages.',
          bnMessage: 'বার্তা পাঠাতে অনুগ্রহ করে লগইন করুন।',
        ),
      );
      return;
    }

    _messageController.clear();

    final message = ChatMessage(
      id: '',
      text: text,
      senderId: uid,
      isMe: true,
      time: DateTime.now().toIso8601String(),
      type: MessageType.text,
    );

    try {
      await ref.read(chatRepositoryProvider).sendMessage(
            widget.chatId,
            message,
            otherUserId: widget.otherUserId,
            productId: widget.productId,
          );
    } catch (e) {
      if (_messageController.text.isEmpty) {
        _messageController.text = text;
      }
      if (mounted) {
        AppErrorHandler.showError(context, e);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final messagesAsync = ref.watch(chatMessagesStreamProvider(widget.chatId));

    // Determine product details
    String pName = widget.productName;
    String pPrice = widget.productPrice;
    String pImage = widget.productImageUrl;
    
    // If we have an ID but missing details, fetch them
    if (widget.productId != null && (pName.isEmpty || pPrice.isEmpty)) {
       final productAsync = ref.watch(productByIdProvider(widget.productId!));
       productAsync.whenData((product) {
         if (product != null) {
           pName = product.title;
           pPrice = product.formattedPrice;
           pImage = product.imageUrl;
         }
       });
    }

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 1, // Slight shadow
        titleSpacing: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        title: InkWell(
          onTap: widget.otherUserId.isEmpty
              ? null
              : () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => SellerProfileScreen(
                        userId: widget.otherUserId,
                        userName: widget.otherUserName,
                        userAvatar: widget.otherUserAvatar,
                      ),
                    ),
                  );
                },
          child: Row(
            children: [
            CircleAvatar(
              radius: 20,
              backgroundImage: CachedNetworkImageProvider(widget.otherUserAvatar.isNotEmpty ? widget.otherUserAvatar : "https://ui-avatars.com/api/?name=${widget.otherUserName}&background=random"),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                   Text(
                     widget.otherUserName,
                     style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.bold, fontSize: 16),
                     overflow: TextOverflow.ellipsis,
                   ),
                   if (pName.isNotEmpty)
                     Text(
                       'Chatting about $pName ($pPrice)',
                       style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
                       overflow: TextOverflow.ellipsis,
                     ),
                ],
              ),
            ),
          ],
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.info_outline, color: AppColors.textPrimary),
            onPressed: () {
               // Show product details or safety tips
            },
          ),
        ],
      ),
      body: Column(
        children: [
          if (pName.isNotEmpty || pImage.isNotEmpty)
            Container(
               margin: const EdgeInsets.all(16),
               padding: const EdgeInsets.all(12),
               decoration: BoxDecoration(
                 color: const Color(0xFFFFF9E5), // Light Yellow bg for product
                 borderRadius: BorderRadius.circular(16),
                 border: Border.all(color: AppColors.secondary.withValues(alpha: 0.2)),
               ),
               child: Row(
                 children: [
                   ClipRRect(
                     borderRadius: BorderRadius.circular(8),
                     child: pImage.isNotEmpty
                         ? CachedNetworkImage(
                             imageUrl: pImage,
                             width: 60,
                             height: 60,
                             fit: BoxFit.cover,
                             errorWidget: (context, url, error) => const Icon(Icons.image_not_supported),
                           )
                         : Container(
                             width: 60,
                             height: 60,
                             color: Colors.grey.shade200,
                             child: const Icon(Icons.shopping_bag_outlined, color: Colors.grey),
                           ),
                   ),
                   const SizedBox(width: 12),
                   Expanded(
                     child: Column(
                       crossAxisAlignment: CrossAxisAlignment.start,
                       children: [
                         Text(
                           pName,
                           style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                           maxLines: 1, overflow: TextOverflow.ellipsis,
                         ),
                         Text(
                           pPrice,
                           style: const TextStyle(color: AppColors.engagement, fontWeight: FontWeight.bold, fontSize: 14),
                         ),
                       ],
                     ),
                   ),
                   const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey),
                 ],
               ),
            ),
          
          Expanded(
            child: messagesAsync.when(
              data: (messages) => ListView.builder(
                reverse: true,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: messages.length,
                itemBuilder: (context, index) {
                  final message = messages[index];
                  // Hack for isMe: comparing strictly might be hard without user ID.
                  // I'll update ChatMessage logic below.
                  return _MessageBubble(message: message);
                },
              ),
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, stack) => AppErrorView(error: err),
            ),
          ),
          
          // Input Area
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, -2)),
              ],
            ),
            child: Row(
               children: [
                 Container(
                   padding: const EdgeInsets.all(8),
                   decoration: const BoxDecoration(
                     color: Color(0xFF6C757D), // Greyish
                     shape: BoxShape.circle,
                   ),
                   child: const Icon(Icons.add, color: Colors.white, size: 24),
                 ),
                 const SizedBox(width: 12),
                 Expanded(
                   child: Container(
                     padding: const EdgeInsets.symmetric(horizontal: 16),
                     height: 50,
                     decoration: BoxDecoration(
                       color: Colors.grey.shade100,
                       borderRadius: BorderRadius.circular(24),
                     ),
                     alignment: Alignment.centerLeft,
                     child: TextField(
                       controller: _messageController,
                       decoration: InputDecoration(
                         hintText: l10n.typeMessage,
                         border: InputBorder.none,
                       ),
                       onSubmitted: (_) => _sendMessage(),
                     ),
                   ),
                 ),
                 IconButton(
                   icon: const Icon(Icons.send, color: AppColors.primary),
                   onPressed: _sendMessage,
                 )
               ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MessageBubble extends ConsumerWidget {
  final ChatMessage message;
  const _MessageBubble({required this.message});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Ideally we check message.senderId == currentUser.uid
    // For now relying on message.isMe (which needs to be set correctly on fetch)
    
    if (message.type == MessageType.deal) {
       return GestureDetector(
         onTap: () {
            showDialog(
              context: context,
              builder: (context) => const BuyerFeedbackModal(),
            );
         },
         child: Container(
         width: double.infinity,
         margin: const EdgeInsets.only(top: 8, bottom: 24, left: 40), // Indent to align roughly right
         padding: const EdgeInsets.symmetric(vertical: 24),
         decoration: BoxDecoration(
           color: const Color(0xFF10B981), // Green
           borderRadius: BorderRadius.circular(24),
         ),
         child: const Icon(Icons.check_circle_outline_rounded, color: Colors.white, size: 40),
       ),
       );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        mainAxisAlignment: message.isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!message.isMe) ...[
            const CircleAvatar(
              radius: 16,
              backgroundImage: NetworkImage("https://ui-avatars.com/api/?name=User&background=random"), // Placeholder for other user
            ),
            const SizedBox(width: 8),
          ],
          
          Flexible(
            child: Column(
              crossAxisAlignment: message.isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: message.isMe ? AppColors.primary : const Color(0xFFF3F4F6),
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(20),
                      topRight: const Radius.circular(20),
                      bottomLeft: message.isMe ? const Radius.circular(20) : Radius.zero,
                      bottomRight: message.isMe ? Radius.zero : const Radius.circular(20),
                    ),
                  ),
                  child: Text(
                    message.text,
                    style: TextStyle(
                      color: message.isMe ? Colors.white : AppColors.textPrimary,
                      fontSize: 16,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  message.time, // Format logic needed
                  style: const TextStyle(fontSize: 10, color: Colors.grey),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
