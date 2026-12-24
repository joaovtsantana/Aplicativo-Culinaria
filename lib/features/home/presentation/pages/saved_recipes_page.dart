import 'package:flutter/material.dart';

import '../../../../models/app_user.dart';
import '../../../../models/recipe.dart';
import '../../../../repositories/saved_recipe_repository.dart';
import '../widgets/recipe_card.dart';
import 'recipe_detail_page.dart';

class SavedRecipesPage extends StatefulWidget {
  const SavedRecipesPage({required this.user, super.key});

  final AppUser user;

  @override
  State<SavedRecipesPage> createState() => _SavedRecipesPageState();
}

class _SavedRecipesPageState extends State<SavedRecipesPage> {
  final _savedRecipeRepository = const SavedRecipeRepository();
  var _recipes = const <Recipe>[];
  var _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadRecipes();
  }

  Future<void> _loadRecipes() async {
    final recipes = await _savedRecipeRepository.getAll(userId: widget.user.id);
    if (!mounted) return;
    setState(() {
      _recipes = recipes;
      _isLoading = false;
    });
  }

  void _removeRecipe(Recipe recipe) {
    setState(() {
      _recipes = _recipes.where((item) => item.id != recipe.id).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Saved recipes')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _recipes.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'You have not saved any recipes yet.',
                  textAlign: TextAlign.center,
                ),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              itemCount: _recipes.length,
              itemBuilder: (_, index) {
                final recipe = _recipes[index];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: RecipeCard(
                    recipe: recipe,
                    userId: widget.user.id,
                    onSavedChanged: (isSaved) {
                      if (!isSaved) _removeRecipe(recipe);
                    },
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => RecipeDetailPage(recipe: recipe),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
    );
  }
}
