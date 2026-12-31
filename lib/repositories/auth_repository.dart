import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:sqflite/sqflite.dart';

import '../core/config/app_config.dart';
import '../database/local_database.dart';
import '../models/app_user.dart';

class AuthRepository {
  const AuthRepository();

  Map<String, String> get _headers => {
    'apikey': AppConfig.supabasePublishableKey,
    'Content-Type': 'application/json',
  };

  Uri _authEndpoint(String path) =>
      Uri.parse('${AppConfig.supabaseUrl}/auth/v1/$path');

  Future<AppUser> register({
    required String name,
    required String username,
    required String email,
    required String password,
    bool rememberMe = true,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    final normalizedUsername = username.trim().toLowerCase();
    final response = await http.post(
      _authEndpoint('signup'),
      headers: _headers,
      body: jsonEncode({
        'email': normalizedEmail,
        'password': password,
        'data': {'name': name.trim(), 'username': normalizedUsername},
      }),
    );
    _ensureSuccess(response);
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final accessToken = data['access_token'] as String?;
    if (accessToken == null || accessToken.isEmpty) {
      throw const AuthException(
        'Account created, but email confirmation is required before signing in.',
      );
    }
    final user = await _saveLocalUser(
      name: name.trim(),
      username: normalizedUsername,
      email: normalizedEmail,
      password: password,
    );
    if (rememberMe) {
      await _saveSession(
        user: user,
        accessToken: accessToken,
        refreshToken: data['refresh_token'] as String?,
      );
    } else {
      await clearRememberedUser();
    }
    return user;
  }

  Future<AppUser> login({
    required String email,
    required String password,
    bool rememberMe = true,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    final response = await http.post(
      _authEndpoint('token?grant_type=password'),
      headers: _headers,
      body: jsonEncode({'email': normalizedEmail, 'password': password}),
    );
    _ensureSuccess(response);
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final authUser = data['user'] as Map<String, dynamic>? ?? const {};
    final metadata =
        authUser['user_metadata'] as Map<String, dynamic>? ?? const {};
    final local = await _findLocalUser(normalizedEmail);
    final name = metadata['name'] as String? ?? local?.name ?? 'Recipe user';
    final username =
        metadata['username'] as String? ??
        local?.username ??
        generateUsername(name);
    final user = await _saveLocalUser(
      name: name,
      username: username,
      email: normalizedEmail,
      password: password,
    );
    if (rememberMe) {
      await _saveSession(
        user: user,
        accessToken: data['access_token'] as String,
        refreshToken: data['refresh_token'] as String?,
      );
    } else {
      await clearRememberedUser();
    }
    return user;
  }

  Future<AppUser?> getRememberedUser() async {
    final db = await LocalDatabase.instance.database;
    final rows = await db.query(
      'auth_session',
      where: 'id = ?',
      whereArgs: [1],
      limit: 1,
    );
    if (rows.isEmpty || rows.first['access_token'] == null) return null;
    final accessToken = rows.first['access_token'] as String;
    final response = await http.get(
      _authEndpoint('user'),
      headers: {..._headers, 'Authorization': 'Bearer $accessToken'},
    );
    if (response.statusCode < 200 || response.statusCode >= 300) {
      await clearRememberedUser();
      return null;
    }
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final metadata = data['user_metadata'] as Map<String, dynamic>? ?? const {};
    final email = data['email'] as String;
    final local = await _findLocalUser(email);
    final name = metadata['name'] as String? ?? local?.name ?? 'Recipe user';
    final username =
        metadata['username'] as String? ??
        local?.username ??
        generateUsername(name);
    return _saveLocalUser(
      name: name,
      username: username,
      email: email,
      password: '',
    );
  }

  Future<void> clearRememberedUser() async {
    final db = await LocalDatabase.instance.database;
    final rows = await db.query(
      'auth_session',
      columns: ['access_token'],
      where: 'id = ?',
      whereArgs: [1],
      limit: 1,
    );
    final token = rows.isEmpty ? null : rows.first['access_token'] as String?;
    if (token != null && token.isNotEmpty) {
      await http.post(
        _authEndpoint('logout'),
        headers: {..._headers, 'Authorization': 'Bearer $token'},
      );
    }
    await db.delete('auth_session', where: 'id = ?', whereArgs: [1]);
  }

  Future<void> changePassword({
    required int userId,
    required String currentPassword,
    required String newPassword,
  }) async {
    final user = await _findLocalUserById(userId);
    if (user == null) throw const AuthException('User not found.');
    final loginResponse = await http.post(
      _authEndpoint('token?grant_type=password'),
      headers: _headers,
      body: jsonEncode({'email': user.email, 'password': currentPassword}),
    );
    _ensureSuccess(loginResponse);
    final loginData = jsonDecode(loginResponse.body) as Map<String, dynamic>;
    final token = loginData['access_token'] as String;
    final response = await http.put(
      _authEndpoint('user'),
      headers: {..._headers, 'Authorization': 'Bearer $token'},
      body: jsonEncode({'password': newPassword}),
    );
    _ensureSuccess(response);
    await _saveSession(
      user: user,
      accessToken: token,
      refreshToken: loginData['refresh_token'] as String?,
    );
  }

  Future<void> updateProfileImagePath({
    required int userId,
    required String imagePath,
  }) async {
    final db = await LocalDatabase.instance.database;
    await db.update(
      'users',
      {'profile_image_path': imagePath},
      where: 'id = ?',
      whereArgs: [userId],
    );
  }

  Future<AppUser?> _findLocalUser(String email) async {
    final db = await LocalDatabase.instance.database;
    final rows = await db.query(
      'users',
      where: 'email = ?',
      whereArgs: [email],
      limit: 1,
    );
    return rows.isEmpty ? null : AppUser.fromDatabase(rows.first);
  }

  Future<AppUser?> _findLocalUserById(int id) async {
    final db = await LocalDatabase.instance.database;
    final rows = await db.query(
      'users',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    return rows.isEmpty ? null : AppUser.fromDatabase(rows.first);
  }

  Future<AppUser> _saveLocalUser({
    required String name,
    required String username,
    required String email,
    required String password,
  }) async {
    final db = await LocalDatabase.instance.database;
    final existing = await _findLocalUser(email);
    final values = {
      'name': name,
      'email': email,
      'username': username,
      'password_hash': _hashPassword(password),
    };
    int id;
    if (existing == null) {
      id = await db.insert('users', {
        ...values,
        'created_at': DateTime.now().toIso8601String(),
      });
    } else {
      id = existing.id;
      await db.update('users', values, where: 'id = ?', whereArgs: [id]);
    }
    final row = await db.query(
      'users',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    return AppUser.fromDatabase(row.first);
  }

  Future<void> _saveSession({
    required AppUser user,
    required String accessToken,
    String? refreshToken,
  }) async {
    final db = await LocalDatabase.instance.database;
    await db.insert('auth_session', {
      'id': 1,
      'user_id': user.id,
      'email': user.email,
      'password_hash': _hashPassword('supabase-auth'),
      'access_token': accessToken,
      'refresh_token': refreshToken,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  void _ensureSuccess(http.Response response) {
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final body = jsonDecode(response.body);
      final message = body is Map<String, dynamic>
          ? (body['msg'] ?? body['message'] ?? body['error_description'])
          : null;
      throw AuthException(
        message?.toString() ?? 'Supabase Auth error (${response.statusCode}).',
      );
    }
  }

  String _hashPassword(String password) {
    return sha256.convert(utf8.encode(password)).toString();
  }

  String generateUsername(String name) {
    final base = name
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    final suffix = Random.secure().nextInt(9000) + 1000;
    return '${base.isEmpty ? 'user' : base}_$suffix';
  }
}

class AuthException implements Exception {
  const AuthException(this.message);

  final String message;

  @override
  String toString() => message;
}
