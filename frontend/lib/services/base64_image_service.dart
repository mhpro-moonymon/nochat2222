import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import '../config/app_config.dart';

class Base64ImageService {
  static const String _baseUrl = AppConfig.baseUrl;

  /// Convert image file to base64 string
  static Future<String?> imageToBase64(File imageFile) async {
    try {
      Uint8List bytes = await imageFile.readAsBytes();
      String base64String = base64Encode(bytes);
      return base64String;
    } catch (e) {
      print('Error converting image to base64: $e');
      return null;
    }
  }

  /// Convert XFile to base64 string
  static Future<String?> xFileToBase64(XFile imageFile) async {
    try {
      Uint8List bytes = await imageFile.readAsBytes();
      String base64String = base64Encode(bytes);
      return base64String;
    } catch (e) {
      print('Error converting XFile to base64: $e');
      return null;
    }
  }

  /// Upload base64 image to server
  static Future<Map<String, dynamic>?> uploadBase64Image({
    required String base64Data,
    required String type, // 'profile', 'private', 'verification', 'general'
    required String token,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/upload-base64-image'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({'image': base64Data, 'type': type}),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        print('Upload failed: ${response.statusCode} - ${response.body}');
        return null;
      }
    } catch (e) {
      print('Error uploading base64 image: $e');
      return null;
    }
  }

  /// Get base64 image from server
  static Future<String?> getBase64Image({
    required String filename,
    required String token,
  }) async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/get-base64-image/$filename'),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['data']['base64_data'];
      } else {
        print('Get image failed: ${response.statusCode} - ${response.body}');
        return null;
      }
    } catch (e) {
      print('Error getting base64 image: $e');
      return null;
    }
  }

  /// Complete workflow: Pick image, convert to base64, and upload
  static Future<Map<String, dynamic>?> pickAndUploadImage({
    required String type,
    required String token,
    ImageSource source = ImageSource.gallery,
  }) async {
    try {
      // Pick image
      final ImagePicker picker = ImagePicker();
      final XFile? image = await picker.pickImage(
        source: source,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 80,
      );

      if (image == null) {
        return null;
      }

      // Convert to base64
      String? base64Data = await xFileToBase64(image);
      if (base64Data == null) {
        return null;
      }

      // Upload to server
      return await uploadBase64Image(
        base64Data: base64Data,
        type: type,
        token: token,
      );
    } catch (e) {
      print('Error in pickAndUploadImage: $e');
      return null;
    }
  }

  /// Convert base64 to Uint8List for displaying
  static Uint8List? base64ToUint8List(String base64String) {
    try {
      return base64Decode(base64String);
    } catch (e) {
      print('Error converting base64 to Uint8List: $e');
      return null;
    }
  }
}
