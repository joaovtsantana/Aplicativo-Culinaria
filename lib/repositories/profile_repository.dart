import 'dart:convert';

import 'package:http/http.dart' as http;

import '../core/config/app_config.dart';
import '../models/app_user.dart';
import '../models/public_profile.dart';

class ProfileRepository {
  ProfileRepository({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Map<String, String> get _headers => {
    'apikey': AppConfig.supabasePublishableKey,
    'Authorization': 'Bearer ${AppConfig.supabasePublishableKey}',
    'Content-Type': 'application/json',
  };

  Uri get _endpoint =>
      Uri.parse('${AppConfig.supabaseUrl}/rest/v1/public_profiles');

  Future<void> sync(AppUser user) async {
    final response = await _client.post(
      _endpoint.replace(queryParameters: {'on_conflict': 'email'}),
      headers: {
        ..._headers,
        'Prefer': 'resolution=merge-duplicates,return=minimal',
      },
      body: jsonEncode({
        'email': user.email,
        'username': user.username,
        'display_name': user.name,
      }),
    );
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ProfileException(
        'Unable to sync profile (${response.statusCode}): ${response.body}',
      );
    }
  }

  Future<List<PublicProfile>> getAll() async {
    final response = await _client.get(
      _endpoint.replace(
        queryParameters: {
          'select': 'email,username,display_name',
          'order': 'username.asc',
        },
      ),
      headers: _headers,
    );
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ProfileException(
        'Unable to load users (${response.statusCode}): ${response.body}',
      );
    }
    final decoded = jsonDecode(response.body);
    if (decoded is! List) {
      throw const ProfileException('Invalid profiles response.');
    }
    return decoded
        .map((item) => PublicProfile.fromJson(item as Map<String, dynamic>))
        .toList();
  }
}

class ProfileException implements Exception {
  const ProfileException(this.message);

  final String message;
}
