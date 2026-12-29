import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:sqflite/sqflite.dart';

import '../database/local_database.dart';
import '../models/app_user.dart';

class AuthRepository {
  const AuthRepository();

  Future<AppUser> register({
    required String name,
    required String username,
    required String email,
    required String password,
    bool rememberMe = true,
  }) async {
    final db = await LocalDatabase.instance.database;
    final normalizedEmail = email.trim().toLowerCase();
    final normalizedUsername = username.trim().toLowerCase();
    final existingUsername = await db.query(
      'users',
      where: 'username = ?',
      whereArgs: [normalizedUsername],
      limit: 1,
    );
    if (existingUsername.isNotEmpty) {
      throw const AuthException('This username is already in use.');
    }
    final existing = await db.query(
      'users',
      where: 'email = ?',
      whereArgs: [normalizedEmail],
      limit: 1,
    );
    if (existing.isNotEmpty) {
      throw const AuthException('An account with this email already exists.');
    }

    final id = await db.insert('users', {
      'name': name.trim(),
      'email': normalizedEmail,
      'username': normalizedUsername,
      'password_hash': _hashPassword(password),
      'created_at': DateTime.now().toIso8601String(),
    });

    final user = AppUser(
      id: id,
      name: name.trim(),
      email: normalizedEmail,
      username: normalizedUsername,
    );
    if (rememberMe) {
      await _saveSession(user: user, passwordHash: _hashPassword(password));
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
    final db = await LocalDatabase.instance.database;
    final rows = await db.query(
      'users',
      where: 'email = ? AND password_hash = ?',
      whereArgs: [email.trim().toLowerCase(), _hashPassword(password)],
      limit: 1,
    );
    if (rows.isEmpty) {
      throw const AuthException('Invalid email or password.');
    }
    final user = AppUser.fromDatabase(rows.first);
    if (rememberMe) {
      await _saveSession(
        user: user,
        passwordHash: rows.first['password_hash'] as String,
      );
    } else {
      await clearRememberedUser();
    }
    return user;
  }

  Future<AppUser?> getRememberedUser() async {
    final db = await LocalDatabase.instance.database;
    final rows = await db.rawQuery('''
      SELECT users.*
      FROM auth_session
      INNER JOIN users ON users.id = auth_session.user_id
      WHERE auth_session.id = 1
      AND users.email = auth_session.email
      AND users.password_hash = auth_session.password_hash
      LIMIT 1
    ''');
    if (rows.isEmpty) {
      await clearRememberedUser();
      return null;
    }
    return AppUser.fromDatabase(rows.first);
  }

  Future<void> clearRememberedUser() async {
    final db = await LocalDatabase.instance.database;
    await db.delete('auth_session', where: 'id = ?', whereArgs: [1]);
  }

  Future<void> changePassword({
    required int userId,
    required String currentPassword,
    required String newPassword,
  }) async {
    final db = await LocalDatabase.instance.database;
    final matchingUser = await db.query(
      'users',
      columns: ['id'],
      where: 'id = ? AND password_hash = ?',
      whereArgs: [userId, _hashPassword(currentPassword)],
      limit: 1,
    );
    if (matchingUser.isEmpty) {
      throw const AuthException('Current password is incorrect.');
    }

    await db.update(
      'users',
      {'password_hash': _hashPassword(newPassword)},
      where: 'id = ?',
      whereArgs: [userId],
    );
    await db.update(
      'auth_session',
      {'password_hash': _hashPassword(newPassword)},
      where: 'id = ? AND user_id = ?',
      whereArgs: [1, userId],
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

  Future<void> _saveSession({
    required AppUser user,
    required String passwordHash,
  }) async {
    final db = await LocalDatabase.instance.database;
    await db.insert('auth_session', {
      'id': 1,
      'user_id': user.id,
      'email': user.email,
      'password_hash': passwordHash,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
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
