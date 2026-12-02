import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:orbit/core/providers/navigation_provider.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/app_error_view.dart';
import '../models/notification_model.dart';
import '../widgets/notification_shimmer.dart';
import '../repositories/notification_repository.dart';
import '../../auth/providers/user_provider.dart';
import '../../chat/screens/chat_list_screen.dart'; // Redirect to list for now
// import '../../selling_studio/screens/product_detail_screen.dart'; // Future integration

class NotificationScreen extends ConsumerWidget {
  const NotificationScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notificationsAsync = ref.watch(notificationsStreamProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: const Text('Notifications', style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        elevation: 0,
        leading: const BackButton(color: AppColors.textPrimary),
        actions: [
          IconButton(
            onPressed: () {
              // Mark all as read logic could go here
            },
            icon: const Icon(Icons.done_all, color: AppColors.primary),
             tooltip: 'Mark all as read',
          ),
        ],
      ),
      body: notificationsAsync.when(
        data: (notifications) {
          if (notifications.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.notifications_off_outlined, size: 64, color: Colors.grey),
                  SizedBox(height: 16),
                  Text('No notifications yet', style: TextStyle(color: Colors.grey)),
                ],
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: notifications.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final notification = notifications[index];
              return _NotificationTile(notification: notification);
            },
          );
        },
        loading: () => ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: 8,
          separatorBuilder: (_, __) => const SizedBox(height: 12),
          itemBuilder: (context, index) => const NotificationShimmer(),
        ),
        error: (err, stack) => AppErrorView(
          error: err,
          onRetry: () => ref.invalidate(notificationsStreamProvider),
        ),
      ),
    );
  }
}

class _NotificationTile extends ConsumerWidget {
  final NotificationModel notification;
  const _NotificationTile({required this.notification});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Icon & Color Logic
    IconData icon;
    Color color;
    Color bgColor;

    switch (notification.type) {
      case NotificationType.admin:
        icon = Icons.admin_panel_settings;
        color = const Color(0xFFFF5A5F); // Coral
        bgColor = const Color(0xFFFFEBEE);
        break;
      case NotificationType.post:
        icon = Icons.inventory_2;
        color = const Color(0xFF006A4E); // Green
        bgColor = const Color(0xFFE8F5E9);
        break;
      case NotificationType.message:
        icon = Icons.chat_bubble;
        color = const Color(0xFF2196F3); // Blue
        bgColor = const Color(0xFFE3F2FD);
        break;
    }

    return GestureDetector(
      onTap: () async {
        // Mark as read
        if (!notification.isRead) {
           final user = ref.read(userProvider).value;
           if (user != null) {
             ref.read(notificationRepositoryProvider).markAsRead(user.uid, notification.id);
           }
        }

        // Action Logic
        if (notification.type == NotificationType.admin) {
          showDialog(
            context: context,
            builder: (_) => AlertDialog(
              title: Text(notification.title),
              content: Text(notification.body),
              actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close'))],
            ),
          );
        } else if (notification.type == NotificationType.message) {
           // Switch to Chat Tab (Index 3)
           ref.read(navigationProvider.notifier).setIndex(3);
           Navigator.pop(context); // Go back to MainScreen which will now show ChatList
        } else {
           // For post, typically navigate to product details. 
           // Since we don't have the product object here easily without fetching, 
           // we'll just show a snackbar or navigate if we had the screen ready for ID-only nav.
           ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Tapped specific notification')));
        }
      },
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: notification.isRead ? Colors.white : Colors.blue.withOpacity(0.05),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade200),
          boxShadow: [
             if (!notification.isRead)
               BoxShadow(color: Colors.blue.withOpacity(0.1), blurRadius: 8, offset: const Offset(0, 2)),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: bgColor,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                   Row(
                     mainAxisAlignment: MainAxisAlignment.spaceBetween,
                     children: [
                       Expanded(
                         child: Text(
                           notification.title,
                           style: TextStyle(
                             fontWeight: notification.isRead ? FontWeight.w600 : FontWeight.bold,
                             fontSize: 15,
                             color: AppColors.textPrimary,
                           ),
                         ),
                       ),
                       Text(
                         _formatTime(notification.createdAt),
                         style: const TextStyle(fontSize: 11, color: Colors.grey),
                       ),
                     ],
                   ),
                   const SizedBox(height: 4),
                   Text(
                     notification.body,
                     style: TextStyle(
                       fontSize: 13,
                       color: notification.isRead ? Colors.grey : AppColors.textSecondary,
                     ),
                     maxLines: 2,
                     overflow: TextOverflow.ellipsis,
                   ),
                ],
              ),
            ),
            if (!notification.isRead)
               Padding(
                 padding: const EdgeInsets.only(left: 8.0, top: 12),
                 child: Container(
                   width: 8, height: 8,
                   decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
                 ),
               ),
          ],
        ),
      ),
    );
  }

  String _formatTime(DateTime time) {
    if (DateTime.now().difference(time).inDays < 1) {
      return DateFormat.jm().format(time);
    }
    return DateFormat.MMMd().format(time);
  }
}
