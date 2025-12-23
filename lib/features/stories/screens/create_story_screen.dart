import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:orbit/core/constants/app_colors.dart';
import '../repositories/story_repository.dart';
import '../../auth/providers/user_provider.dart';

class CreateStoryScreen extends ConsumerStatefulWidget {
  const CreateStoryScreen({super.key});

  @override
  ConsumerState<CreateStoryScreen> createState() => _CreateStoryScreenState();
}

class _CreateStoryScreenState extends ConsumerState<CreateStoryScreen> {
  XFile? _imageFile;
  final TextEditingController _textController = TextEditingController();
  bool _isUploading = false;
  Offset _textPos = const Offset(50, 100); // Initial position

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      setState(() {
        _imageFile = pickedFile;
      });
    }
  }

  Future<void> _uploadStory() async {
    if (_imageFile == null) return;

    setState(() => _isUploading = true);

    try {
      final user = ref.read(userProvider).value;
      if (user == null) throw Exception("User not logged in");

      await ref.read(storyRepositoryProvider).addStory(
        imageFile: _imageFile!, 
        textOverlay: _textController.text.trim(),
        userId: user.uid,
        userDisplayName: user.displayName ?? 'Orbit User',
        userPhotoUrl: user.photoUrl,
      );

      if (mounted) {
        Navigator.pop(context); // Close screen on success
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Upload failed: $e')));
      }
    } finally {
      if (mounted) {
        setState(() => _isUploading = false);
      }
    }
  }

  void _addEmoji(String emoji) {
    // Insert emoji at cursor or append
    final text = _textController.text;
    final selection = _textController.selection;
    if (selection.isValid && selection.start >= 0) {
       final newText = text.replaceRange(selection.start, selection.end, emoji);
       _textController.value = TextEditingValue(
         text: newText,
         selection: TextSelection.collapsed(offset: selection.start + emoji.length),
       );
    } else {
       _textController.text += emoji;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          if (_imageFile != null)
            TextButton(
              onPressed: _isUploading ? null : _uploadStory,
              child: _isUploading 
                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) 
                  : const Text('Post', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)),
            ),
        ],
      ),
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: _imageFile == null
                    ? GestureDetector(
                        onTap: _pickImage,
                        child: Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade900,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: const Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.add_a_photo, color: Colors.white70, size: 48),
                              SizedBox(height: 8),
                              Text("Pick Image", style: TextStyle(color: Colors.white70)),
                            ],
                          ),
                        ),
                      )
                    : Stack(
                        alignment: Alignment.center,
                        children: [
                          _imageFile != null 
                              ? Image.file(
                                  File(_imageFile!.path), 
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) {
                                    return Center(child: Text('Error: $error', style: const TextStyle(color: Colors.red)));
                                  },
                                )
                              : Image.network(_imageFile!.path, fit: BoxFit.cover), // Fallback/Web logic if needed, but mainly file for mobile
                          // Text Overlay
                          // Text Overlay (Movable)
                          Positioned(
                             top: _textPos.dy,
                             left: _textPos.dx,
                             child: GestureDetector(
                               onPanUpdate: (details) {
                                 setState(() {
                                   _textPos += details.delta;
                                 });
                               },
                               child: Container(
                                 width: 300, // Limit width
                                 padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                 decoration: BoxDecoration(
                                   color: Colors.black.withOpacity(0.6), // Darker background
                                   borderRadius: BorderRadius.circular(8),
                                   border: Border.all(color: Colors.white24), // Subtle border
                                 ),
                                 child: TextField(
                                   controller: _textController,
                                   style: const TextStyle(
                                     color: Colors.white, 
                                     fontSize: 24, 
                                     fontWeight: FontWeight.bold,
                                     shadows: [Shadow(color: Colors.black, blurRadius: 4)],
                                   ),
                                   decoration: const InputDecoration(
                                     hintText: 'Type something...',
                                     hintStyle: TextStyle(color: Colors.white70),
                                     border: InputBorder.none,
                                     fillColor: Colors.transparent, 
                                     filled: true,
                                   ),
                                   textAlign: TextAlign.center,
                                   maxLines: null,
                                 ),
                               ),
                             ),
                          ),
                          
                          // Emoji Quick Bar
                          Positioned(
                            bottom: 100,
                            child: Container(
                              height: 50,
                              padding: const EdgeInsets.symmetric(horizontal: 16),
                              decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(30)),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  _EmojiButton('🔥', onTap: () => _addEmoji('🔥')),
                                  const SizedBox(width: 12),
                                  _EmojiButton('❤️', onTap: () => _addEmoji('❤️')),
                                  const SizedBox(width: 12),
                                  _EmojiButton('😍', onTap: () => _addEmoji('😍')),
                                  const SizedBox(width: 12),
                                  _EmojiButton('😂', onTap: () => _addEmoji('😂')),
                                  const SizedBox(width: 12),
                                  _EmojiButton('👍', onTap: () => _addEmoji('👍')),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmojiButton extends StatelessWidget {
  final String emoji;
  final VoidCallback onTap;
  const _EmojiButton(this.emoji, {required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Text(emoji, style: const TextStyle(fontSize: 24)),
    );
  }
}
