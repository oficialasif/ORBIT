import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/story_model.dart';
import '../repositories/story_repository.dart';
import '../../auth/providers/user_provider.dart'; // import user provider
import 'package:orbit/core/constants/app_colors.dart';
import '../../../../core/widgets/user_avatar.dart';

class StoryViewScreen extends StatelessWidget {
  final StoryModel story;

  const StoryViewScreen({super.key, required this.story});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // Story Image
          Center(
            child: Image.network(
              story.imageUrl,
              fit: BoxFit.contain,
              loadingBuilder: (context, child, loadingProgress) {
                if (loadingProgress == null) return child;
                return const CircularProgressIndicator(color: Colors.white);
              },
              errorBuilder: (_, __, ___) => const Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.broken_image, color: Colors.white, size: 48),
                  SizedBox(height: 8),
                  Text("Failed to load story", style: TextStyle(color: Colors.white)),
                ],
              ),
            ),
          ),
          
          // Header (User Info + Close)
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                children: [
                  UserAvatar(
                    imageUrl: story.userPhotoUrl,
                    radius: 20,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    story.userDisplayName,
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                  const Spacer(),
                  Consumer(
                    builder: (context, ref, _) {
                      final currentUser = ref.watch(userProvider).value;
                      final isOwner = currentUser?.uid == story.userId;

                      return Row(
                        children: [
                          if (isOwner)
                           IconButton(
                            icon: const Icon(Icons.delete_outline, color: Colors.white), // Use red or white? White matches theme.
                            onPressed: () {
                               // Confirm Delete
                               showDialog(
                                 context: context,
                                 builder: (context) => AlertDialog(
                                   title: const Text('Delete Story'),
                                   content: const Text('Are you sure you want to delete this story?'),
                                   actions: [
                                      TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
                                      ElevatedButton(
                                        style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                                        onPressed: () {
                                           ref.read(storyRepositoryProvider).deleteStory(story.id);
                                           Navigator.pop(context); // Close dialog
                                           Navigator.pop(context); // Close screen
                                        }, 
                                        child: const Text('Delete', style: TextStyle(color: Colors.white)),
                                      ),
                                   ],
                                 ),
                               );
                            },
                          ),
                          IconButton(
                            icon: const Icon(Icons.close, color: Colors.white),
                            onPressed: () => Navigator.pop(context),
                          ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
          
          // Text Overlay (if any)
          if (story.textOverlay != null && story.textOverlay!.isNotEmpty)
            Positioned(
              bottom: 100,
              left: 20,
              right: 20,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  story.textOverlay!,
                  style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
