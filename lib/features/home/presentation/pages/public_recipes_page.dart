import 'package:flutter/material.dart';

import '../../../../models/public_recipe.dart';
import '../../../../repositories/public_recipe_repository.dart';

class PublicRecipesPage extends StatefulWidget {
  const PublicRecipesPage({super.key});

  @override
  State<PublicRecipesPage> createState() => _PublicRecipesPageState();
}

class _PublicRecipesPageState extends State<PublicRecipesPage> {
  final _repository = PublicRecipeRepository();
  var _recipes = const <PublicRecipe>[];
  var _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadRecipes();
  }

  Future<void> _loadRecipes() async {
    try {
      final recipes = await _repository.getAll();
      if (!mounted) return;
      setState(() {
        _recipes = recipes;
        _isLoading = false;
      });
    } on PublicRecipeException catch (error) {
      if (!mounted) return;
      setState(() {
        _errorMessage = error.message;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Community recipes')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
          ? Center(child: Text(_errorMessage!, textAlign: TextAlign.center))
          : _recipes.isEmpty
          ? const Center(
              child: Text(
                'No public recipes yet.',
                textAlign: TextAlign.center,
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              itemCount: _recipes.length,
              itemBuilder: (_, index) =>
                  _PublicRecipeCard(recipe: _recipes[index]),
            ),
    );
  }
}

class _PublicRecipeCard extends StatelessWidget {
  const _PublicRecipeCard({required this.recipe});

  final PublicRecipe recipe;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: ExpansionTile(
        leading: const CircleAvatar(child: Icon(Icons.public)),
        title: Text(recipe.title),
        subtitle: Text('By ${recipe.authorName}'),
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
