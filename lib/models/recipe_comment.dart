class RecipeComment {
  const RecipeComment({
    required this.id,
    required this.userName,
    required this.content,
    required this.createdAt,
  });

  final String id;
  final String userName;
  final String content;
  final DateTime createdAt;

  factory RecipeComment.fromJson(Map<String, dynamic> json) {
    return RecipeComment(
      id: json['id'].toString(),
      userName: json['user_name'] as String? ?? 'Community member',
      content: json['content'] as String,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }
}
