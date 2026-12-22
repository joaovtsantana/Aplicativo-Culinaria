import 'dart:convert';

import 'package:http/http.dart' as http;

import '../core/config/app_config.dart';
import '../models/app_user.dart';
import '../models/recipe_comment.dart';

class RecipeRatingSummary {
  const RecipeRatingSummary({required this.average, required this.count});

  final double average;
  final int count;
}

class RecipeFeedbackRepository {
  RecipeFeedbackRepository({http.Client? client})
    : _client = client ?? http.Client();

  final http.Client _client;

  Map<String, String> get _headers => {
    'apikey': AppConfig.supabasePublishableKey,
    'Authorization': 'Bearer ${AppConfig.supabasePublishableKey}',
    'Content-Type': 'application/json',
  };

  Uri _endpoint(String table) =>
      Uri.parse('${AppConfig.supabaseUrl}/rest/v1/$table');

  Future<RecipeRatingSummary> getRatingSummary({
    required String recipeId,
  }) async {
    final response = await _client.get(
      _endpoint('recipe_ratings').replace(
        queryParameters: {'select': 'rating', 'recipe_id': 'eq.$recipeId'},
      ),
      headers: _headers,
    );
    _ensureSuccess(response);
    final data = jsonDecode(response.body) as List<dynamic>;
    final ratings = data
        .map((item) => (item as Map<String, dynamic>)['rating'] as num)
        .toList();
    if (ratings.isEmpty) return const RecipeRatingSummary(average: 0, count: 0);
    final total = ratings.fold<double>(0, (sum, rating) => sum + rating);
    return RecipeRatingSummary(
      average: total / ratings.length,
      count: ratings.length,
    );
  }

  Future<void> saveRating({
    required String recipeId,
    required AppUser user,
    required int rating,
  }) async {
    final response = await _client.post(
      _endpoint('recipe_ratings')
          .replace(queryParameters: {'on_conflict': 'recipe_id,user_key'}),
      headers: {
        ..._headers,
        'Prefer': 'resolution=merge-duplicates,return=minimal',
      },
      body: jsonEncode({
        'recipe_id': int.parse(recipeId),
        'user_key': user.email,
        'user_name': user.name,
        'rating': rating,
      }),
    );
    _ensureSuccess(response);
  }

  Future<List<RecipeComment>> getComments({required String recipeId}) async {
    final response = await _client.get(
      _endpoint('recipe_comments').replace(
        queryParameters: {
          'select': 'id,recipe_id,user_key,user_name,content,parent_id,created_at',
          'recipe_id': 'eq.$recipeId',
          'order': 'created_at.desc',
        },
      ),
      headers: _headers,
    );
    _ensureSuccess(response);
    final data = jsonDecode(response.body) as List<dynamic>;
    return data
        .map((item) => RecipeComment.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<void> addComment({
    required String recipeId,
    required AppUser user,
    required String content,
    String? parentId,
  }) async {
    final response = await _client.post(
      _endpoint('recipe_comments'),
      headers: {..._headers, 'Prefer': 'return=minimal'},
      body: jsonEncode({
        'recipe_id': int.parse(recipeId),
        'user_key': user.email,
        'user_name': user.name,
        'content': content.trim(),
        if (parentId != null) 'parent_id': int.parse(parentId),
      }),
    );
    _ensureSuccess(response);
  }

  void _ensureSuccess(http.Response response) {
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw RecipeFeedbackException(
        'Supabase error (${response.statusCode}): ${response.body}',
      );
    }
  }
}

class RecipeFeedbackException implements Exception {
  const RecipeFeedbackException(this.message);

  final String message;

  @override
  String toString() => message;
}
