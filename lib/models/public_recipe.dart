class PublicRecipe {
  const PublicRecipe({
    required this.id,
    required this.authorKey,
    required this.authorName,
    this.authorUsername = '',
    required this.title,
    required this.ingredients,
    required this.instructions,
    required this.createdAt,
    this.imageUrl = '',
  });

  final String id;
  final String authorKey;
  final String authorName;
  final String authorUsername;
  final String title;
  final String ingredients;
  final String instructions;
  final DateTime createdAt;
  final String imageUrl;

  factory PublicRecipe.fromJson(Map<String, dynamic> json) {
    return PublicRecipe(
      id: json['id'].toString(),
      authorKey: json['author_key'] as String? ?? '',
      authorName: json['author_name'] as String? ?? 'Community member',
      authorUsername: json['author_username'] as String? ?? '',
      title: json['title'] as String,
      ingredients: json['ingredients'] as String,
      instructions: json['instructions'] as String,
      createdAt: DateTime.parse(json['created_at'] as String),
      imageUrl: json['image_url'] as String? ?? '',
    );
  }
}
