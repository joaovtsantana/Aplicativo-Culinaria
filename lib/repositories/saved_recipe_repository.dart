import 'package:sqflite/sqflite.dart';

import '../database/local_database.dart';
import '../models/recipe.dart';

class SavedRecipeRepository {
  const SavedRecipeRepository();

  Future<bool> isSaved({required int userId, required int recipeId}) async {
    final db = await LocalDatabase.instance.database;
    final rows = await db.query(
      'saved_recipes',
      columns: ['recipe_id'],
      where: 'user_id = ? AND recipe_id = ?',
      whereArgs: [userId, recipeId],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  Future<void> save({required int userId, required Recipe recipe}) async {
    final db = await LocalDatabase.instance.database;
    await db.insert(
      'saved_recipes',
      {
        'user_id': userId,
        'recipe_id': recipe.id,
        'title': recipe.title,
        'image_url': recipe.imageUrl,
        'saved_at': DateTime.now().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> remove({required int userId, required int recipeId}) async {
    final db = await LocalDatabase.instance.database;
    await db.delete(
      'saved_recipes',
      where: 'user_id = ? AND recipe_id = ?',
      whereArgs: [userId, recipeId],
    );
  }

  Future<List<Recipe>> getAll({required int userId}) async {
    final db = await LocalDatabase.instance.database;
    final rows = await db.query(
      'saved_recipes',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'saved_at DESC',
    );
    return rows
        .map(
          (row) => Recipe(
            id: row['recipe_id'] as int,
            title: row['title'] as String,
            imageUrl: row['image_url'] as String,
          ),
        )
        .toList();
  }
}
