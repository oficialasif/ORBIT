import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../auth/providers/user_provider.dart';
import '../repositories/chat_repository.dart';
import 'chat_screen.dart';
import 'package:cached_network_image/cached_network_image.dart';

class ChatListScreen extends ConsumerWidget {
  const ChatListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userAsync = ref.watch(userProvider);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text(
          'Messages',
          style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
        automaticallyImplyLeading: false, // Hide back button if on main tab
      ),
      body: userAsync.when(
        data: (user) {
          if (user == null) return const Center(child: Text("Please login to view messages"));
          
          return StreamBuilder(
            stream: ref.read(chatRepositoryProvider).getChats(user.uid),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return Center(child: Text('Error: ${snapshot.error}'));
              }
              
              final chats = snapshot.data ?? [];
              
              if (chats.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.chat_bubble_outline, size: 64, color: Colors.grey[300]),
                      const SizedBox(height: 16),
                      const Text("No messages yet", style: TextStyle(color: Colors.grey)),
                    ],
                  ),
                );
              }

              return ListView.separated(
                itemCount: chats.length,
                separatorBuilder: (ctx, i) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  final chat = chats[index];
                  final participants = List<String>.from(chat['participants'] ?? []);
                  final otherUserId = participants.firstWhere((id) => id != user.uid, orElse: () => '');
                  
                  if (otherUserId.isEmpty) return const SizedBox.shrink();

                  return _ChatListItem(
                    chat: chat,
                    otherUserId: otherUserId,
                  );
                },
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, s) => Center(child: Text('Error loading user: $e')),
      ),
    );
  }
}

class _ChatListItem extends ConsumerWidget {
  final Map<String, dynamic> chat;
  final String otherUserId;

  const _ChatListItem({required this.chat, required this.otherUserId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final otherUserAsync = ref.watch(userByIdProvider(otherUserId));

    return otherUserAsync.when(
      data: (otherUser) {
        final name = otherUser?.displayName ?? 'Unknown User';
        final avatarUrl = otherUser?.photoUrl ?? '';
        
        return ListTile(
          leading: CircleAvatar(
             backgroundImage: CachedNetworkImageProvider(avatarUrl.isNotEmpty ? avatarUrl : "https://ui-avatars.com/api/?name=$name&background=random"),
          ),
          title: Text(name, style: const TextStyle(fontWeight: FontWeight.bold)),
          subtitle: Text(
            chat['lastMessage'] ?? 'Start chatting...',
            maxLines: 1, 
            overflow: TextOverflow.ellipsis
          ),
          trailing: Text(
            _formatDate(chat['updatedAt']),
            style: const TextStyle(fontSize: 12, color: Colors.grey),
          ),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => ChatScreen(
                  chatId: chat['id'],
                  otherUserId: otherUserId, // Added identifier for proper profile nav
                  otherUserName: name,
                  otherUserAvatar: avatarUrl, 
                  productId: chat['productId'], // Pass Product ID for fetching details
                ),
              ),
            );
          },
        );
      },
      loading: () => const ListTile(
        leading: CircleAvatar(child: Icon(Icons.person)),
        title: Text("Loading..."),
        subtitle: Text("..."),
      ),
      error: (_, __) => const SizedBox.shrink(),
    );
  }

  String _formatDate(dynamic timestamp) {
    if (timestamp == null) return '';
    // Basic date formatting, can be improved
    return 'Now'; 
  }
}
