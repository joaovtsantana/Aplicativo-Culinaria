import 'dart:convert';

import 'package:http/http.dart' as http;

import '../core/config/app_config.dart';
import '../models/app_user.dart';
import '../models/public_recipe.dart';
import '../models/user_recipe.dart';

class PublicRecipeRepository {
  PublicRecipeRepository({http.Client? client})
    : _client = client ?? http.Client();

  final http.Client _client;

  Map<String, String> get _headers => {
    'apikey': AppConfig.supabasePublishableKey,
    'Content-Type': 'application/json',
  };

  Uri get _endpoint =>
      Uri.parse('${AppConfig.supabaseUrl}/rest/v1/public_recipes');

  Future<PublicRecipe> publish({
    required UserRecipe recipe,
    required AppUser author,
    String imageUrl = '',
  }) async {
    final response = await _client.post(
      _endpoint,
      headers: {..._headers, 'Prefer': 'return=representation'},
      body: jsonEncode({
        'author_name': author.name,
        'author_key': author.email,
        'author_username': author.username,
        'title': recipe.title,
        'ingredients': recipe.ingredients,
        'instructions': recipe.instructions,
        'image_url': imageUrl,
        'is_public': true,
      }),
    );
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw PublicRecipeException(
        'Unable to publish recipe (${response.statusCode}): ${response.body}',
      );
    }
    final decoded = jsonDecode(response.body);
    if (decoded is! List || decoded.isEmpty) {
      throw const PublicRecipeException(
        'Supabase did not return the published recipe.',
      );
    }
    return PublicRecipe.fromJson(decoded.first as Map<String, dynamic>);
  }

  Future<List<PublicRecipe>> getAll() async {
    final uri = _endpoint.replace(
      queryParameters: {
        'select': 'id,author_name,author_username,author_key,title,ingredients,instructions,image_url,created_at',
        'is_public': 'eq.true',
        'order': 'created_at.desc',
      },
    );
    final response = await _client.get(uri, headers: _headers);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw PublicRecipeException(
        'Unable to load community recipes (${response.statusCode}): ${response.body}',
      );
    }
    final decoded = jsonDecode(response.body);
    if (decoded is! List) {
      throw const PublicRecipeException('Invalid response from Supabase.');
    }
    return decoded
        .map((item) => PublicRecipe.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<void> update({
    required String recipeId,
    required AppUser author,
    required String title,
    required String ingredients,
    required String instructions,
    String? imageUrl,
    bool? isPublic,
  }) async {
    final response = await _client.patch(
      _endpoint.replace(queryParameters: {'id': 'eq.$recipeId'}),
      headers: {..._headers, 'Prefer': 'return=minimal'},
      body: jsonEncode({
        'author_name': author.name,
        'author_key': author.email,
        'author_username': author.username,
        'title': title.trim(),
        'ingredients': ingredients.trim(),
        'instructions': instructions.trim(),
        if (imageUrl != null) 'image_url': imageUrl,
        if (isPublic != null) 'is_public': isPublic,
      }),
    );
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw PublicRecipeException(
        'Unable to update recipe (${response.statusCode}): ${response.body}',
      );
    }
  }

  Future<void> setVisibility({
    required String recipeId,
    required AppUser author,
    required bool isPublic,
  }) async {
    final response = await _client.post(
      Uri.parse('${AppConfig.supabaseUrl}/rest/v1/rpc/set_recipe_visibility'),
      headers: {..._headers, 'Prefer': 'return=minimal'},
      body: jsonEncode({
        'recipe_id': int.parse(recipeId),
        'author_email': author.email,
        'make_public': isPublic,
      }),
    );
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw PublicRecipeException(
        'Unable to change recipe visibility (${response.statusCode}): ${response.body}',
      );
    }
  }
}

class PublicRecipeException implements Exception {
  const PublicRecipeException(this.message);

  final String message;

  @override
  String toString() => message;
}
