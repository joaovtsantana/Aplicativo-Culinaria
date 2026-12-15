class Recipe {
  const Recipe({required this.id, required this.title, required this.imageUrl});

  final int id;
  final String title;
  final String imageUrl;

  factory Recipe.fromSpoonacularJson(Map<String, dynamic> json) {
    return Recipe(
      id: (json['id'] as num).toInt(),
      title: json['title'] as String? ?? 'Receita sem título',
      imageUrl: json['image'] as String? ?? '',
    );
  }
}
