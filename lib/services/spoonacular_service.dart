import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/recipe.dart';

class SpoonacularService {
  SpoonacularService({http.Client? client}) : _client = client ?? http.Client();

  static const _apiKey = String.fromEnvironment('SPOONACULAR_API_KEY');
  static const _baseUrl = 'https://api.spoonacular.com/recipes/complexSearch';

  final http.Client _client;

  Future<List<Recipe>> searchRecipes(String query) async {
    if (_apiKey.isEmpty) {
      throw const SpoonacularException(
        'Configure a chave SPOONACULAR_API_KEY para fazer buscas.',
      );
    }

    final uri = Uri.parse(_baseUrl).replace(
      queryParameters: {
        'apiKey': _apiKey,
        'query': query,
        'number': '20',
        'addRecipeInformation': 'false',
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
      throw SpoonacularException('Erro de conexão com a Spoonacular: $error');
    }

    final decodedBody = jsonDecode(response.body);
    if (decodedBody is! Map<String, dynamic>) {
      throw const SpoonacularException('A API retornou uma resposta inválida.');
    }
    final body = decodedBody;

    if (response.statusCode != 200) {
      final message =
          body['message'] as String? ??
          'A Spoonacular retornou o código ${response.statusCode}.';
      throw SpoonacularException(message);
    }

    final results = body['results'] as List<dynamic>? ?? const [];
    return results
        .map((item) => Recipe.fromSpoonacularJson(item as Map<String, dynamic>))
        .toList();
  }
}

class SpoonacularException implements Exception {
  const SpoonacularException(this.message);

  final String message;

  @override
  String toString() => message;
}
