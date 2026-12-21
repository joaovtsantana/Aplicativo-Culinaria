import 'dart:convert';

import 'package:crypto/crypto.dart';

import '../database/local_database.dart';
import '../models/app_user.dart';

class AuthRepository {
  const AuthRepository();

  Future<AppUser> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final db = await LocalDatabase.instance.database;
    final normalizedEmail = email.trim().toLowerCase();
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
      'password_hash': _hashPassword(password),
      'created_at': DateTime.now().toIso8601String(),
    });

    return AppUser(id: id, name: name.trim(), email: normalizedEmail);
  }

  Future<AppUser> login({
    required String email,
    required String password,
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
    return AppUser.fromDatabase(rows.first);
  }

  String _hashPassword(String password) {
    return sha256.convert(utf8.encode(password)).toString();
  }
}

class AuthException implements Exception {
  const AuthException(this.message);

  final String message;

  @override
  String toString() => message;
}
