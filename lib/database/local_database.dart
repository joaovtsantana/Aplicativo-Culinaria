import 'dart:io';

import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class LocalDatabase {
  LocalDatabase._();

  static final instance = LocalDatabase._();
  Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;

    if (Platform.isMacOS || Platform.isWindows || Platform.isLinux) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }

    final databasesPath = await getDatabasesPath();
    final databasePath = path.join(databasesPath, 'recipe_project.db');
    _database = await openDatabase(
      databasePath,
      version: 13,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE users (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            email TEXT NOT NULL UNIQUE,
            username TEXT NOT NULL UNIQUE,
            password_hash TEXT NOT NULL,
            profile_image_path TEXT,
            created_at TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE auth_session (
            id INTEGER PRIMARY KEY CHECK (id = 1),
            user_id INTEGER NOT NULL,
            email TEXT NOT NULL,
            password_hash TEXT NOT NULL,
            access_token TEXT,
            refresh_token TEXT,
            FOREIGN KEY (user_id) REFERENCES users (id)
          )
        ''');
        await db.execute('''
          CREATE TABLE saved_recipes (
            user_id INTEGER NOT NULL,
            recipe_id INTEGER NOT NULL,
            title TEXT NOT NULL,
            image_url TEXT NOT NULL,
            summary TEXT NOT NULL DEFAULT '',
            ingredients_json TEXT NOT NULL DEFAULT '[]',
            instructions TEXT NOT NULL DEFAULT '',
            ready_in_minutes INTEGER,
            servings INTEGER,
            saved_at TEXT NOT NULL,
            PRIMARY KEY (user_id, recipe_id),
            FOREIGN KEY (user_id) REFERENCES users (id)
          )
        ''');
        await db.execute('''
          CREATE TABLE user_recipes (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            user_id INTEGER NOT NULL,
            public_recipe_id TEXT,
            image_path TEXT,
            image_url TEXT NOT NULL DEFAULT '',
            is_public INTEGER NOT NULL DEFAULT 1,
            title TEXT NOT NULL,
            ingredients TEXT NOT NULL,
            instructions TEXT NOT NULL,
            created_at TEXT NOT NULL,
            FOREIGN KEY (user_id) REFERENCES users (id)
          )
        ''');
        await db.execute('''
          CREATE TABLE saved_community_recipes (
            user_id INTEGER NOT NULL,
            public_recipe_id TEXT NOT NULL,
            author_name TEXT NOT NULL,
            author_key TEXT NOT NULL,
            title TEXT NOT NULL,
            ingredients TEXT NOT NULL,
            instructions TEXT NOT NULL,
            saved_at TEXT NOT NULL,
            PRIMARY KEY (user_id, public_recipe_id),
            FOREIGN KEY (user_id) REFERENCES users (id)
          )
        ''');
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute('''
            CREATE TABLE auth_session (
              id INTEGER PRIMARY KEY CHECK (id = 1),
              user_id INTEGER NOT NULL,
              email TEXT NOT NULL,
              password_hash TEXT NOT NULL,
              FOREIGN KEY (user_id) REFERENCES users (id)
            )
          ''');
        }
        if (oldVersion < 3) {
          await db.execute('''
            CREATE TABLE saved_recipes (
              user_id INTEGER NOT NULL,
              recipe_id INTEGER NOT NULL,
              title TEXT NOT NULL,
              image_url TEXT NOT NULL,
              saved_at TEXT NOT NULL,
              PRIMARY KEY (user_id, recipe_id),
              FOREIGN KEY (user_id) REFERENCES users (id)
            )
          ''');
        }
        if (oldVersion < 4) {
          await db.execute('''
            CREATE TABLE user_recipes (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              user_id INTEGER NOT NULL,
              title TEXT NOT NULL,
              ingredients TEXT NOT NULL,
              instructions TEXT NOT NULL,
              created_at TEXT NOT NULL,
              FOREIGN KEY (user_id) REFERENCES users (id)
            )
          ''');
        }
        if (oldVersion < 5) {
          await db.execute('''
            CREATE TABLE saved_community_recipes (
              user_id INTEGER NOT NULL,
              public_recipe_id TEXT NOT NULL,
              author_name TEXT NOT NULL,
              author_key TEXT NOT NULL,
              title TEXT NOT NULL,
              ingredients TEXT NOT NULL,
              instructions TEXT NOT NULL,
              saved_at TEXT NOT NULL,
              PRIMARY KEY (user_id, public_recipe_id),
              FOREIGN KEY (user_id) REFERENCES users (id)
            )
          ''');
        }
        if (oldVersion >= 5 && oldVersion < 6) {
          await db.execute(
            "ALTER TABLE saved_community_recipes ADD COLUMN author_key TEXT NOT NULL DEFAULT ''",
          );
        }
        if (oldVersion < 7) {
          await db.execute(
            "ALTER TABLE saved_recipes ADD COLUMN summary TEXT NOT NULL DEFAULT ''",
          );
          await db.execute(
            "ALTER TABLE saved_recipes ADD COLUMN ingredients_json TEXT NOT NULL DEFAULT '[]'",
          );
          await db.execute(
            "ALTER TABLE saved_recipes ADD COLUMN instructions TEXT NOT NULL DEFAULT ''",
          );
          await db.execute(
            'ALTER TABLE saved_recipes ADD COLUMN ready_in_minutes INTEGER',
          );
          await db.execute(
            'ALTER TABLE saved_recipes ADD COLUMN servings INTEGER',
          );
        }
        if (oldVersion < 8) {
          await db.execute(
            'ALTER TABLE user_recipes ADD COLUMN public_recipe_id TEXT',
          );
        }
        if (oldVersion < 9) {
          await db.execute(
            'ALTER TABLE user_recipes ADD COLUMN image_path TEXT',
          );
          await db.execute(
            "ALTER TABLE user_recipes ADD COLUMN image_url TEXT NOT NULL DEFAULT ''",
          );
        }
        if (oldVersion < 10) {
          await db.execute(
            'ALTER TABLE users ADD COLUMN profile_image_path TEXT',
          );
        }
        if (oldVersion < 11) {
          await db.execute('ALTER TABLE users ADD COLUMN username TEXT');
          await db.execute(
            "UPDATE users SET username = 'user_' || lower(substr(hex(randomblob(4)), 1, 8)) WHERE username IS NULL OR username = ''",
          );
        }
        if (oldVersion < 12) {
          await db.execute(
            'ALTER TABLE user_recipes ADD COLUMN is_public INTEGER NOT NULL DEFAULT 1',
          );
        }
        if (oldVersion < 13) {
          await db.execute(
            'ALTER TABLE auth_session ADD COLUMN access_token TEXT',
          );
          await db.execute(
            'ALTER TABLE auth_session ADD COLUMN refresh_token TEXT',
          );
        }
      },
    );
    return _database!;
  }
}
