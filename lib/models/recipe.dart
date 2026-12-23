class Recipe {
  const Recipe({
    required this.id,
    required this.title,
    required this.imageUrl,
    this.summary = '',
    this.ingredients = const [],
    this.instructions = '',
    this.readyInMinutes,
    this.servings,
  });

  final int id;
  final String title;
  final String imageUrl;
  final String summary;
  final List<String> ingredients;
  final String instructions;
  final int? readyInMinutes;
  final int? servings;

  factory Recipe.fromSpoonacularJson(Map<String, dynamic> json) {
    final extendedIngredients = json['extendedIngredients'] as List<dynamic>?;
    return Recipe(
      id: (json['id'] as num).toInt(),
      title: json['title'] as String? ?? 'Untitled recipe',
      imageUrl: json['image'] as String? ?? '',
      summary: _cleanHtml(json['summary'] as String? ?? ''),
      ingredients: extendedIngredients
              ?.map(
                (item) => _cleanHtml(
                  (item as Map<String, dynamic>)['original'] as String? ?? '',
                ),
              )
              .where((item) => item.isNotEmpty)
              .toList() ??
          const [],
      instructions: _cleanHtml(json['instructions'] as String? ?? ''),
      readyInMinutes: (json['readyInMinutes'] as num?)?.toInt(),
      servings: (json['servings'] as num?)?.toInt(),
    );
  }
}

String _cleanHtml(String value) {
  return value
      .replaceAll(RegExp(r'<[^>]*>'), ' ')
      .replaceAll('&amp;', '&')
      .replaceAll('&nbsp;', ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}
