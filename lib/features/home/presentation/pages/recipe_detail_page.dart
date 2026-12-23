import 'package:flutter/material.dart';

import '../../../../models/recipe.dart';

class RecipeDetailPage extends StatelessWidget {
  const RecipeDetailPage({required this.recipe, super.key});

  final Recipe recipe;

  String _highResolutionImageUrl(String imageUrl) {
    final resizedUrl = imageUrl.replaceFirst(
      RegExp(r'-\d+x\d+(?=\.[a-zA-Z]+(?:\?|$))'),
      '-636x393',
    );
    if (resizedUrl != imageUrl) return resizedUrl;
    return 'https://img.spoonacular.com/recipes/${recipe.id}-636x393.jpg';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Recipe details')),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          SizedBox(
            height: 240,
            child: recipe.imageUrl.isEmpty
                ? const ColoredBox(
                    color: Color(0xFFFFD8B8),
                    child: Center(
                      child: Icon(
                        Icons.restaurant,
                        size: 72,
                        color: Color(0xFFE86A33),
                      ),
                    ),
                  )
                : Image.network(
                    _highResolutionImageUrl(recipe.imageUrl),
                    cacheWidth: 1200,
                    filterQuality: FilterQuality.high,
                    fit: BoxFit.cover,
                    loadingBuilder: (context, child, loadingProgress) {
                      if (loadingProgress == null) return child;
                      return const ColoredBox(
                        color: Color(0xFFFFD8B8),
                        child: Center(child: CircularProgressIndicator()),
                      );
                    },
                    errorBuilder: (_, __, ___) => Image.network(
                      recipe.imageUrl,
                      cacheWidth: 1200,
                      filterQuality: FilterQuality.high,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const ColoredBox(
                        color: Color(0xFFFFD8B8),
                        child: Center(child: Icon(Icons.restaurant, size: 72)),
                      ),
                    ),
                  ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  recipe.title,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 12),
                if (recipe.readyInMinutes != null || recipe.servings != null)
                  Wrap(
                    spacing: 16,
                    runSpacing: 8,
                    children: [
                      if (recipe.readyInMinutes != null)
                        Chip(
                          avatar: const Icon(Icons.timer_outlined, size: 18),
                          label: Text('${recipe.readyInMinutes} min'),
                        ),
                      if (recipe.servings != null)
                        Chip(
                          avatar: const Icon(Icons.people_outline, size: 18),
                          label: Text('${recipe.servings} servings'),
                        ),
                    ],
                  ),
                if (recipe.summary.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  _Section(
                    title: 'About this recipe',
                    child: Text(recipe.summary),
                  ),
                ],
                if (recipe.ingredients.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  _Section(
                    title: 'Ingredients',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: recipe.ingredients
                          .map(
                            (ingredient) => Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('•  '),
                                  Expanded(child: Text(ingredient)),
                                ],
                              ),
                            ),
                          )
                          .toList(),
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                _Section(
                  title: 'Preparation method',
                  child: Text(
                    recipe.instructions.isEmpty
                        ? 'Preparation instructions are not available for this recipe.'
                        : recipe.instructions,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        child,
      ],
    );
  }
}
