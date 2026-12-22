import 'package:sqflite/sqflite.dart';

import '../database/local_database.dart';
import '../models/public_recipe.dart';

class SavedCommunityRecipeRepository {
  const SavedCommunityRecipeRepository();

  Future<bool> isSaved({
    required int userId,
    required String publicRecipeId,
  }) async {
    final db = await LocalDatabase.instance.database;
    final rows = await db.query(
      'saved_community_recipes',
      columns: ['public_recipe_id'],
      where: 'user_id = ? AND public_recipe_id = ?',
      whereArgs: [userId, publicRecipeId],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  Future<void> save({required int userId, required PublicRecipe recipe}) async {
    final db = await LocalDatabase.instance.database;
    await db.insert('saved_community_recipes', {
      'user_id': userId,
      'public_recipe_id': recipe.id,
      'author_name': recipe.authorName,
      'author_key': recipe.authorKey,
      'title': recipe.title,
      'ingredients': recipe.ingredients,
      'instructions': recipe.instructions,
      'saved_at': DateTime.now().toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> remove({
    required int userId,
    required String publicRecipeId,
  }) async {
    final db = await LocalDatabase.instance.database;
    await db.delete(
      'saved_community_recipes',
      where: 'user_id = ? AND public_recipe_id = ?',
      whereArgs: [userId, publicRecipeId],
    );
  }

  Future<List<PublicRecipe>> getAll({required int userId}) async {
    final db = await LocalDatabase.instance.database;
    final rows = await db.query(
      'saved_community_recipes',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'saved_at DESC',
    );
    return rows
        .map(
          (row) => PublicRecipe(
            id: row['public_recipe_id'] as String,
            authorKey: row['author_key'] as String,
            authorName: row['author_name'] as String,
            title: row['title'] as String,
            ingredients: row['ingredients'] as String,
            instructions: row['instructions'] as String,
            createdAt: DateTime.parse(row['saved_at'] as String),
          ),
        )
        .toList();
  }
}
