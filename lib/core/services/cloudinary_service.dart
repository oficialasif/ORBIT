import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:cloudinary_flutter/cloudinary_context.dart';
import 'package:cloudinary_url_gen/cloudinary.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import '../utils/app_error_handler.dart';

class CloudinaryService {
  static const String cloudName = String.fromEnvironment(
    'CLOUDINARY_CLOUD_NAME',
    defaultValue: 'dn7ucxk8a',
  );
  // Prefer unsigned upload preset via --dart-define=CLOUDINARY_UPLOAD_PRESET=...
  // or inject credentials at build time; never hardcode API secrets in source.
  static const String uploadPreset = String.fromEnvironment('CLOUDINARY_UPLOAD_PRESET');
  static const String apiKey = String.fromEnvironment('CLOUDINARY_API_KEY');
  static const String _apiSecret = String.fromEnvironment('CLOUDINARY_API_SECRET');
  static const int maxImageSizeBytes = 5 * 1024 * 1024; // 5 MB

  static void initialize() {
    CloudinaryContext.cloudinary = Cloudinary.fromCloudName(cloudName: cloudName);
  }

  static Future<String?> uploadImage(XFile imageFile) async {
    try {
      final bytes = await imageFile.readAsBytes();
      if (bytes.isEmpty) {
        throw const AppException(
          code: 'empty-file',
          enMessage: 'Selected image file is empty.',
          bnMessage: 'নির্বাচিত ছবির ফাইলটি খালি।',
        );
      }
      if (bytes.length > maxImageSizeBytes) {
        throw const AppException(
          code: 'file-too-large',
          enMessage: 'Image size must be 5 MB or less.',
          bnMessage: 'ছবির সাইজ ৫ মেগাবাইটের কম হতে হবে।',
        );
      }

      final url = Uri.parse('https://api.cloudinary.com/v1_1/$cloudName/image/upload');
      final request = http.MultipartRequest('POST', url);

      if (uploadPreset.isNotEmpty) {
        request.fields['upload_preset'] = uploadPreset;
      } else if (apiKey.isNotEmpty && _apiSecret.isNotEmpty) {
        final timestamp = DateTime.now().millisecondsSinceEpoch ~/ 1000;
        final paramsToSign = 'timestamp=$timestamp$_apiSecret';
        final signature = sha1.convert(utf8.encode(paramsToSign)).toString();

        request.fields['api_key'] = apiKey;
        request.fields['timestamp'] = timestamp.toString();
        request.fields['signature'] = signature;
      } else {
        throw const AppException(
          code: 'upload-misconfigured',
          enMessage: 'Image upload service is not configured. Provide CLOUDINARY_UPLOAD_PRESET.',
          bnMessage: 'ছবি আপলোড সার্ভিস কনফিগার করা নেই।',
        );
      }

      final multipartFile = http.MultipartFile.fromBytes(
        'file',
        bytes,
        filename: imageFile.name,
      );
      request.files.add(multipartFile);

      final response = await request.send().timeout(const Duration(seconds: 25));
      final responseData = await response.stream.toBytes();
      final responseString = utf8.decode(responseData);
      final jsonMap = jsonDecode(responseString) as Map<String, dynamic>;

      if (response.statusCode == 200 && jsonMap['secure_url'] != null) {
        return jsonMap['secure_url'] as String;
      }

      debugPrint('Cloudinary Upload Error (${response.statusCode}): ${jsonMap['error']?['message']}');
      throw const AppException(
        code: 'upload-failed',
        enMessage: 'Could not upload image. Please try another photo.',
        bnMessage: 'ছবি আপলোড করা যায়নি। অনুগ্রহ করে অন্য ছবি দিয়ে চেষ্টা করুন।',
      );
    } on AppException {
      rethrow;
    } on SocketException {
      throw const AppException(
        code: 'network-error',
        enMessage: 'No internet connection while uploading image.',
        bnMessage: 'ছবি আপলোড করার সময় ইন্টারনেট সংযোগ পাওয়া যায়নি।',
      );
    } on TimeoutException {
      throw const AppException(
        code: 'upload-timeout',
        enMessage: 'Image upload timed out. Please try again.',
        bnMessage: 'ছবি আপলোড করতে বেশি সময় লাগছে। আবার চেষ্টা করুন।',
      );
    } catch (e) {
      debugPrint('Cloudinary Exception: $e');
      throw const AppException(
        code: 'upload-unknown',
        enMessage: 'Failed to upload image. Please try again.',
        bnMessage: 'ছবি আপলোড ব্যর্থ হয়েছে। আবার চেষ্টা করুন।',
      );
    }
  }
}

