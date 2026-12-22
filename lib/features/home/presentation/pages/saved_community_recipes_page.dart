import 'package:flutter/material.dart';

import '../../../../models/app_user.dart';
import '../../../../models/public_recipe.dart';
import '../../../../repositories/saved_community_recipe_repository.dart';
import 'public_recipes_page.dart';

class SavedCommunityRecipesPage extends StatefulWidget {
  const SavedCommunityRecipesPage({required this.user, super.key});

  final AppUser user;

  @override
  State<SavedCommunityRecipesPage> createState() =>
      _SavedCommunityRecipesPageState();
}

class _SavedCommunityRecipesPageState
    extends State<SavedCommunityRecipesPage> {
  final _repository = const SavedCommunityRecipeRepository();
  var _recipes = const <PublicRecipe>[];
  var _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadRecipes();
  }

  Future<void> _loadRecipes() async {
    final recipes = await _repository.getAll(userId: widget.user.id);
    if (!mounted) return;
    setState(() {
      _recipes = recipes;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Saved community recipes')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _recipes.isEmpty
          ? const Center(
              child: Text(
                'You have not saved any community recipes yet.',
                textAlign: TextAlign.center,
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              itemCount: _recipes.length,
              itemBuilder: (_, index) => CommunityRecipeCard(
                recipe: _recipes[index],
                user: widget.user,
                onSavedChanged: (isSaved) {
                  if (!isSaved) {
                    setState(() {
                      _recipes = _recipes
                          .where((item) => item.id != _recipes[index].id)
                          .toList();
                    });
                  }
                },
              ),
            ),
    );
  }
}
