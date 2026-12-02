import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:orbit/core/constants/app_colors.dart';
import 'package:orbit/core/utils/app_error_handler.dart';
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
        AppErrorHandler.showError(context, e);
      }
    } finally {
      if (mounted) {
        setState(() => _isUploading = false);
      }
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
                          kIsWeb
                              ? Image.network(_imageFile!.path, fit: BoxFit.cover)
                              : Image.file(File(_imageFile!.path), fit: BoxFit.cover),
                          Positioned(
                             bottom: 50,
                             left: 16, right: 16,
                             child: Container(
                               padding: const EdgeInsets.all(8),
                               decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(8)),
                               child: TextField(
                                 controller: _textController,
                                 style: const TextStyle(color: Colors.white),
                                 decoration: const InputDecoration(
                                   hintText: 'Add a caption...',
                                   hintStyle: TextStyle(color: Colors.white70),
                                   border: InputBorder.none,
                                 ),
                                 textAlign: TextAlign.center,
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
