import 'package:flutter/material.dart';

import '../../../../models/recipe.dart';

class RecipeCard extends StatelessWidget {
  const RecipeCard({required this.recipe, super.key});

  final Recipe recipe;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 150,
            color: const Color(0xFFFFD8B8),
            child: recipe.imageUrl.isEmpty
                ? const Center(
                    child: Icon(
                      Icons.restaurant,
                      size: 56,
                      color: Color(0xFFE86A33),
                    ),
                  )
                : Image.network(
                    recipe.imageUrl,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const Icon(Icons.restaurant),
                  ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  recipe.title,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 6),
                const SizedBox(height: 4),
                const Text('Resultado da Spoonacular'),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
