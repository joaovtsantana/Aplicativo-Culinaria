class UserRecipe {
  const UserRecipe({
    required this.id,
    this.publicRecipeId,
    this.imagePath,
    this.imageUrl = '',
    this.isPublic = true,
    required this.title,
    required this.ingredients,
    required this.instructions,
    required this.createdAt,
  });

  final int id;
  final String? publicRecipeId;
  final String? imagePath;
  final String imageUrl;
  final bool isPublic;
  final String title;
  final String ingredients;
  final String instructions;
  final DateTime createdAt;
}
