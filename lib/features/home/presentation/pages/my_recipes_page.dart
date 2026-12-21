import 'package:flutter/material.dart';

import '../../../../models/app_user.dart';
import '../../../../models/user_recipe.dart';
import '../../../../repositories/user_recipe_repository.dart';
import 'create_recipe_page.dart';

class MyRecipesPage extends StatefulWidget {
  const MyRecipesPage({required this.user, super.key});

  final AppUser user;

  @override
  State<MyRecipesPage> createState() => _MyRecipesPageState();
}

class _MyRecipesPageState extends State<MyRecipesPage> {
  final _repository = const UserRecipeRepository();
  var _recipes = const <UserRecipe>[];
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

  Future<void> _createRecipe() async {
    final created = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => CreateRecipePage(user: widget.user)),
    );
    if (created == true) _loadRecipes();
  }

  Future<void> _deleteRecipe(UserRecipe recipe) async {
    await _repository.delete(userId: widget.user.id, recipeId: recipe.id);
    if (!mounted) return;
    setState(() {
      _recipes = _recipes.where((item) => item.id != recipe.id).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My recipes'),
        actions: [
          IconButton(
            tooltip: 'Create recipe',
            onPressed: _createRecipe,
            icon: const Icon(Icons.add),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _createRecipe,
        icon: const Icon(Icons.add),
        label: const Text('Create recipe'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _recipes.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'You have not created any recipes yet.',
                  textAlign: TextAlign.center,
                ),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
              itemCount: _recipes.length,
              itemBuilder: (_, index) => _UserRecipeCard(
                recipe: _recipes[index],
                onDelete: () => _deleteRecipe(_recipes[index]),
              ),
            ),
    );
  }
}

class _UserRecipeCard extends StatelessWidget {
  const _UserRecipeCard({required this.recipe, required this.onDelete});

  final UserRecipe recipe;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: ExpansionTile(
        leading: const CircleAvatar(child: Icon(Icons.restaurant_menu)),
        title: Text(recipe.title),
        subtitle: const Text('Tap to view ingredients and preparation'),
        trailing: IconButton(
          tooltip: 'Delete recipe',
          onPressed: onDelete,
          icon: const Icon(Icons.delete_outline),
        ),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          const Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Ingredients',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(height: 4),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(recipe.ingredients),
          ),
          const SizedBox(height: 16),
          const Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Preparation method',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(height: 4),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(recipe.instructions),
          ),
        ],
      ),
    );
  }
}
