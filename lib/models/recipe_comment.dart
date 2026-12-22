class RecipeComment {
  const RecipeComment({
    required this.id,
    required this.recipeId,
    required this.userKey,
    required this.userName,
    required this.content,
    required this.createdAt,
    this.parentId,
  });

  final String id;
  final String recipeId;
  final String userKey;
  final String userName;
  final String content;
  final DateTime createdAt;
  final String? parentId;

  factory RecipeComment.fromJson(Map<String, dynamic> json) {
    return RecipeComment(
      id: json['id'].toString(),
      recipeId: json['recipe_id'].toString(),
      userKey: json['user_key'] as String? ?? '',
      userName: json['user_name'] as String? ?? 'Community member',
      content: json['content'] as String,
      createdAt: DateTime.parse(json['created_at'] as String),
      parentId: json['parent_id']?.toString(),
    );
  }
}
