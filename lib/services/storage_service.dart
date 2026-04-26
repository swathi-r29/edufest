import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

class StorageService {
  // ── CLOUDINARY CONFIG ─────────────────────────────────────
  final String _cloudName    = 'dlhzhs6vv';
  final String _uploadPreset = 'edufest';
  final Dio    _dio          = Dio();

  Future<String> uploadEventPoster(File file, String eventId, {Function(double)? onProgress}) async {
    try {
      if (!await file.exists()) {
        throw 'Local file does not exist at ${file.path}';
      }

      final String url = 'https://api.cloudinary.com/v1_1/$_cloudName/image/upload';
      
      // Prepare form data
      final formData = FormData.fromMap({
        'file': await MultipartFile.fromFile(file.path),
        'upload_preset': _uploadPreset,
      });

      debugPrint('>>> UPLOADING TO CLOUDINARY: $url');

      // 1. Post to Cloudinary
      final response = await _dio.post(
        url,
        data: formData,
        onSendProgress: (sent, total) {
          if (total > 0 && onProgress != null) {
            onProgress(sent / total);
          }
          debugPrint('>>> Upload Progress: ${(sent / total * 100).toStringAsFixed(0)}%');
        },
      );

      if (response.statusCode == 200) {
        final secureUrl = response.data['secure_url'] as String;
        debugPrint('>>> Upload Success: $secureUrl');
        return secureUrl;
      }
      
      throw 'Cloudinary upload failed with status: ${response.statusCode}';
    } catch (e) {
      debugPrint('>>> CLOUDINARY UPLOAD ERROR: $e');
      if (e is DioException) {
        debugPrint('>>> Dio Detail: ${e.response?.data}');
        throw 'Upload Error: ${e.response?.data['error']?['message'] ?? e.message}';
      }
      throw 'Upload Error: $e';
    }
  }

  Future<String> uploadProfilePhoto(File file, String userId) async {
    // Reuse the Cloudinary logic
    return uploadEventPoster(file, userId);
  }

  Future<void> deleteFile(String downloadUrl) async {
    // NOTE: Cloudinary deletion requires API Key & Secret (Signed request).
    // For unsigned client-side uploads, deletion is typically handled via a backend
    // or by letting files expire/exist until manually cleaned in the dashboard.
    debugPrint('>>> Skipping deleteFile: Cloudinary unsigned API does not support direct deletion by URL.');
  }
}
