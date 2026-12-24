import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../core/config/app_config.dart';
import '../models/recipe.dart';

class SpoonacularService {
  SpoonacularService({http.Client? client}) : _client = client ?? http.Client();

  static const _buildApiKey = String.fromEnvironment('SPOONACULAR_API_KEY');
  static const _baseUrl = 'https://api.spoonacular.com/recipes/complexSearch';

  final http.Client _client;

  String get _apiKey =>
      _buildApiKey.isNotEmpty ? _buildApiKey : AppConfig.spoonacularApiKey;

  Future<List<Recipe>> searchRecipes(String query) async {
    if (_apiKey.isEmpty || _apiKey == 'PASTE_YOUR_SPOONACULAR_API_KEY_HERE') {
      throw const SpoonacularException(
        'Configure the SPOONACULAR_API_KEY to search for recipes.',
      );
    }

    final uri = Uri.parse(_baseUrl).replace(
      queryParameters: {
        'apiKey': _apiKey,
        'query': query,
        'number': '20',
        'addRecipeInformation': 'true',
        'fillIngredients': 'true',
      },
    );

    late final http.Response response;
    try {
      response = await _client.get(uri).timeout(const Duration(seconds: 15));
    } on TimeoutException {
      throw const SpoonacularException(
        'A Spoonacular demorou para responder. Tente novamente.',
      );
    } on http.ClientException catch (error) {
      throw SpoonacularException('Connection error with Spoonacular: $error');
    }

    final decodedBody = jsonDecode(response.body);
    if (decodedBody is! Map<String, dynamic>) {
      throw const SpoonacularException('The API returned an invalid response.');
    }
    final body = decodedBody;

    if (response.statusCode != 200) {
      final message =
          body['message'] as String? ??
          'Spoonacular returned status code ${response.statusCode}.';
      throw SpoonacularException(message);
    }

    final results = body['results'] as List<dynamic>? ?? const [];
    return results
        .map((item) => Recipe.fromSpoonacularJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<Recipe> getRecipeDetails(int recipeId) async {
    if (_apiKey.isEmpty || _apiKey == 'PASTE_YOUR_SPOONACULAR_API_KEY_HERE') {
      throw const SpoonacularException(
        'Configure the SPOONACULAR_API_KEY to load recipe details.',
      );
    }

    final uri = Uri.parse(
      'https://api.spoonacular.com/recipes/$recipeId/information',
    ).replace(queryParameters: {'apiKey': _apiKey});

    late final http.Response response;
    try {
      response = await _client.get(uri).timeout(const Duration(seconds: 15));
    } on TimeoutException {
      throw const SpoonacularException(
        'A Spoonacular demorou para responder. Tente novamente.',
      );
    } on http.ClientException catch (error) {
      throw SpoonacularException('Connection error with Spoonacular: $error');
    }

    final decodedBody = jsonDecode(response.body);
    if (decodedBody is! Map<String, dynamic>) {
      throw const SpoonacularException('The API returned an invalid response.');
    }
    if (response.statusCode != 200) {
      throw SpoonacularException(
        decodedBody['message'] as String? ??
            'Spoonacular returned status code ${response.statusCode}.',
      );
    }
    return Recipe.fromSpoonacularJson(decodedBody);
  }
}

class SpoonacularException implements Exception {
  const SpoonacularException(this.message);

  final String message;

  @override
  String toString() => message;
}
