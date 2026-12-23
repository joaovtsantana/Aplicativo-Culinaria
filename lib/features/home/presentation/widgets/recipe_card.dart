import 'package:flutter/material.dart';

import '../../../../models/recipe.dart';
import '../../../../repositories/saved_recipe_repository.dart';

class RecipeCard extends StatefulWidget {
  const RecipeCard({
    required this.recipe,
    this.userId,
    this.onSavedChanged,
    this.onTap,
    super.key,
  });

  final Recipe recipe;
  final int? userId;
  final ValueChanged<bool>? onSavedChanged;
  final VoidCallback? onTap;

  @override
  State<RecipeCard> createState() => _RecipeCardState();
}

class _RecipeCardState extends State<RecipeCard> {
  final _savedRecipeRepository = const SavedRecipeRepository();
  var _isSaved = false;
  var _isUpdating = false;

  @override
  void initState() {
    super.initState();
    _loadSavedState();
  }

  Future<void> _loadSavedState() async {
    final userId = widget.userId;
    if (userId == null) return;
    final isSaved = await _savedRecipeRepository.isSaved(
      userId: userId,
      recipeId: widget.recipe.id,
    );
    if (mounted) setState(() => _isSaved = isSaved);
  }

  Future<void> _toggleSaved() async {
    final userId = widget.userId;
    if (userId == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Sign in to save recipes.')));
      return;
    }

    setState(() => _isUpdating = true);
    try {
      if (_isSaved) {
        await _savedRecipeRepository.remove(
          userId: userId,
          recipeId: widget.recipe.id,
        );
      } else {
        await _savedRecipeRepository.save(
          userId: userId,
          recipe: widget.recipe,
        );
      }
      if (!mounted) return;
      setState(() => _isSaved = !_isSaved);
      widget.onSavedChanged?.call(_isSaved);
    } finally {
      if (mounted) setState(() => _isUpdating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: widget.onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
          Container(
            height: 150,
            color: const Color(0xFFFFD8B8),
            child: widget.recipe.imageUrl.isEmpty
                ? const Center(
                    child: Icon(
                      Icons.restaurant,
                      size: 56,
                      color: Color(0xFFE86A33),
                    ),
                  )
                : Image.network(
                    widget.recipe.imageUrl,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const Icon(Icons.restaurant),
                  ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.recipe.title,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 6),
                      const Text('Spoonacular result'),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: _isSaved ? 'Remove saved recipe' : 'Save recipe',
                  onPressed: _isUpdating ? null : _toggleSaved,
                  icon: _isUpdating
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Icon(_isSaved ? Icons.bookmark : Icons.bookmark_border),
                ),
              ],
            ),
          ),
          ],
        ),
      ),
    );
  }
}
