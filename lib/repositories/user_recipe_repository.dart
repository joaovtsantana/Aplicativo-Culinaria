import '../database/local_database.dart';
import '../models/user_recipe.dart';

class UserRecipeRepository {
  const UserRecipeRepository();

  Future<UserRecipe> create({
    required int userId,
    required String title,
    required String ingredients,
    required String instructions,
    String? imagePath,
  }) async {
    final db = await LocalDatabase.instance.database;
    final id = await db.insert('user_recipes', {
      'user_id': userId,
      'title': title.trim(),
      'ingredients': ingredients.trim(),
      'instructions': instructions.trim(),
      'image_path': imagePath,
      'created_at': DateTime.now().toIso8601String(),
    });
    return UserRecipe(
      id: id,
      title: title.trim(),
      ingredients: ingredients.trim(),
      instructions: instructions.trim(),
      createdAt: DateTime.now(),
      imagePath: imagePath,
    );
  }

  Future<List<UserRecipe>> getAll({required int userId}) async {
    final db = await LocalDatabase.instance.database;
    final rows = await db.query(
      'user_recipes',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'created_at DESC',
    );
    return rows
        .map(
          (row) => UserRecipe(
            id: row['id'] as int,
            publicRecipeId: row['public_recipe_id'] as String?,
            imagePath: row['image_path'] as String?,
            imageUrl: row['image_url'] as String? ?? '',
            title: row['title'] as String,
            ingredients: row['ingredients'] as String,
            instructions: row['instructions'] as String,
            createdAt: DateTime.parse(row['created_at'] as String),
          ),
        )
        .toList();
  }

  Future<void> delete({required int userId, required int recipeId}) async {
    final db = await LocalDatabase.instance.database;
    await db.delete(
      'user_recipes',
      where: 'id = ? AND user_id = ?',
      whereArgs: [recipeId, userId],
    );
  }

  Future<void> updateMatching({
    required int userId,
    required String oldTitle,
    required String oldIngredients,
    required String oldInstructions,
    required String title,
    required String ingredients,
    required String instructions,
    String? imagePath,
    String? imageUrl,
  }) async {
    final db = await LocalDatabase.instance.database;
    await db.update(
      'user_recipes',
      {
        'title': title.trim(),
        'ingredients': ingredients.trim(),
        'instructions': instructions.trim(),
        if (imagePath != null) 'image_path': imagePath,
        if (imageUrl != null) 'image_url': imageUrl,
      },
      where:
          'user_id = ? AND title = ? AND ingredients = ? AND instructions = ?',
      whereArgs: [userId, oldTitle, oldIngredients, oldInstructions],
    );
  }

  Future<void> updateById({
    required int userId,
    required int recipeId,
    required String title,
    required String ingredients,
    required String instructions,
    String? imagePath,
    String? imageUrl,
  }) async {
    final db = await LocalDatabase.instance.database;
    await db.update(
      'user_recipes',
      {
        'title': title.trim(),
        'ingredients': ingredients.trim(),
        'instructions': instructions.trim(),
        if (imagePath != null) 'image_path': imagePath,
        if (imageUrl != null) 'image_url': imageUrl,
      },
      where: 'id = ? AND user_id = ?',
      whereArgs: [recipeId, userId],
    );
  }

  Future<void> setPublicRecipeId({
    required int userId,
    required int recipeId,
    required String publicRecipeId,
  }) async {
    final db = await LocalDatabase.instance.database;
    await db.update(
      'user_recipes',
      {'public_recipe_id': publicRecipeId},
      where: 'id = ? AND user_id = ?',
      whereArgs: [recipeId, userId],
    );
  }

  Future<void> setPublication({
    required int userId,
    required int recipeId,
    required String publicRecipeId,
    required String imageUrl,
  }) async {
    final db = await LocalDatabase.instance.database;
    await db.update(
      'user_recipes',
      {'public_recipe_id': publicRecipeId, 'image_url': imageUrl},
      where: 'id = ? AND user_id = ?',
      whereArgs: [recipeId, userId],
    );
  }
}
