import 'dart:io';

import 'package:http/http.dart' as http;

import '../core/config/app_config.dart';

class RecipeImageRepository {
  RecipeImageRepository({http.Client? client})
    : _client = client ?? http.Client();

  final http.Client _client;

  Future<String> upload({required String filePath}) async {
    final file = File(filePath);
    final bytes = await file.readAsBytes();
    final extension = filePath.split('.').last.toLowerCase();
    final safeExtension =
        {'jpg', 'jpeg', 'png', 'webp', 'gif'}.contains(extension)
        ? extension
        : 'jpg';
    final fileName = '${DateTime.now().microsecondsSinceEpoch}.$safeExtension';
    final response = await _client.post(
      Uri.parse(
        '${AppConfig.supabaseUrl}/storage/v1/object/recipe-images/$fileName',
      ),
      headers: {
        'apikey': AppConfig.supabasePublishableKey,
        'Authorization': 'Bearer ${AppConfig.supabasePublishableKey}',
        'Content-Type': _contentType(safeExtension),
        'x-upsert': 'true',
      },
      body: bytes,
    );
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw RecipeImageException(
        'Unable to upload recipe image (${response.statusCode}).',
      );
    }
    return '${AppConfig.supabaseUrl}/storage/v1/object/public/recipe-images/$fileName';
  }

  String _contentType(String extension) {
    switch (extension) {
      case 'png':
        return 'image/png';
      case 'webp':
        return 'image/webp';
      case 'gif':
        return 'image/gif';
      default:
        return 'image/jpeg';
    }
  }
}

class RecipeImageException implements Exception {
  const RecipeImageException(this.message);

  final String message;
}
