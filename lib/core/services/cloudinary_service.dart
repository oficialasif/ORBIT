import 'package:cloudinary_flutter/cloudinary_context.dart';
import 'package:cloudinary_flutter/image/cld_image.dart';
import 'package:cloudinary_url_gen/cloudinary.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:image_picker/image_picker.dart';

class CloudinaryService {
  static const String cloudName = 'dn7ucxk8a';
  static const String apiKey = '494928548467474';
  static const String apiSecret = 'NuheEL5IZUtRfknXbfXExlua1uM'; // DIRECT USE FOR PROTOTYPE ONLY

  static void initialize() {
    CloudinaryContext.cloudinary = Cloudinary.fromCloudName(cloudName: cloudName);
  }

  static Future<String?> uploadImage(XFile imageFile) async {
    try {
      final url = Uri.parse('https://api.cloudinary.com/v1_1/$cloudName/image/upload');
      final request = http.MultipartRequest('POST', url);
      
      final timestamp = DateTime.now().millisecondsSinceEpoch ~/ 1000;
      
      // Generate Signature
      // params to sign: timestamp
      // string to sign: timestamp=1234567890secret_key
      final paramsToSign = 'timestamp=$timestamp$apiSecret';
      final signature = sha1.convert(utf8.encode(paramsToSign)).toString();

      request.fields['api_key'] = apiKey;
      request.fields['timestamp'] = timestamp.toString();
      request.fields['signature'] = signature;

      // Read bytes for web/mobile compatibility
      final bytes = await imageFile.readAsBytes();
      final multipartFile = http.MultipartFile.fromBytes(
        'file', 
        bytes, 
        filename: imageFile.name
      );
      
      request.files.add(multipartFile);

      final response = await request.send();
      final responseData = await response.stream.toBytes();
      final responseString = String.fromCharCodes(responseData);
      final jsonMap = jsonDecode(responseString);

      if (response.statusCode == 200) {
        return jsonMap['secure_url'];
      } else {
        print('Cloudinary Upload Error: ${jsonMap['error']['message']}');
        return null;
      }
    } catch (e) {
      print('Cloudinary Exception: $e');
      return null;
    }
  }
}

