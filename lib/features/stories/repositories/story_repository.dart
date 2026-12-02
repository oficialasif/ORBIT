import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../core/services/cloudinary_service.dart';
import '../../../../core/utils/app_error_handler.dart';
import '../models/story_model.dart';

final storyRepositoryProvider = Provider((ref) => StoryRepository(FirebaseFirestore.instance));

final storiesStreamProvider = StreamProvider.autoDispose<List<StoryModel>>((ref) {
  return ref.watch(storyRepositoryProvider).getStories();
});

class StoryRepository {
  final FirebaseFirestore _firestore;

  StoryRepository(this._firestore);

  // Fetch stories that have not expired (bounded)
  Stream<List<StoryModel>> getStories({int limit = 40}) {
    return _firestore
        .collection('stories')
        .where('expiresAt', isGreaterThan: Timestamp.now())
        .orderBy('expiresAt', descending: false)
        .limit(limit)
        .snapshots()
        .map((snapshot) {
           final stories = snapshot.docs.map((doc) => StoryModel.fromMap(doc.data(), doc.id)).toList();
           // Sort by creation time manually to show newest first
           stories.sort((a, b) => b.createdAt.compareTo(a.createdAt));
           return stories;
        });
  }

  Future<void> addStory({
    required XFile imageFile,
    required String textOverlay,
    required String userId,
    required String userDisplayName,
    String? userPhotoUrl,
  }) async {
    // 1. Upload to Cloudinary (throws AppException on failure)
    final imageUrl = await CloudinaryService.uploadImage(imageFile);
    if (imageUrl == null) {
      throw const AppException(
        code: 'upload-failed',
        enMessage: 'Image upload failed. Please try again.',
        bnMessage: 'ছবি আপলোড করা যায়নি। আবার চেষ্টা করুন।',
      );
    }

    // 2. Create Story Model
    final now = DateTime.now();
    final expiresAt = now.add(const Duration(hours: 24));

    final story = StoryModel(
      id: '',
      userId: userId,
      userDisplayName: userDisplayName,
      userPhotoUrl: userPhotoUrl,
      imageUrl: imageUrl,
      textOverlay: textOverlay.isEmpty ? null : textOverlay,
      createdAt: now,
      expiresAt: expiresAt,
    );

    // 3. Save to Firestore
    await _firestore.collection('stories').add(story.toMap());
  }

  Future<void> deleteStory(String storyId) async {
    await _firestore.collection('stories').doc(storyId).delete();
  }
}
