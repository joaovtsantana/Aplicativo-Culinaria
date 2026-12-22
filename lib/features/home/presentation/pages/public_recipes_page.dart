import 'package:flutter/material.dart';

import '../../../../models/app_user.dart';
import '../../../../models/public_recipe.dart';
import '../../../../repositories/public_recipe_repository.dart';
import '../../../../repositories/saved_community_recipe_repository.dart';
import 'saved_community_recipes_page.dart';

class PublicRecipesPage extends StatefulWidget {
  const PublicRecipesPage({this.user, super.key});

  final AppUser? user;

  @override
  State<PublicRecipesPage> createState() => _PublicRecipesPageState();
}

class _PublicRecipesPageState extends State<PublicRecipesPage> {
  final _repository = PublicRecipeRepository();
  final _filterController = TextEditingController();
  var _recipes = const <PublicRecipe>[];
  var _isLoading = true;
  String? _errorMessage;

  List<PublicRecipe> get _filteredRecipes {
    final filter = _filterController.text.trim().toLowerCase();
    if (filter.isEmpty) return _recipes;
    return _recipes
        .where((recipe) => recipe.title.toLowerCase().contains(filter))
        .toList();
  }

  @override
  void initState() {
    super.initState();
    _loadRecipes();
  }

  @override
  void dispose() {
    _filterController.dispose();
    super.dispose();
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

  Future<void> _openSavedRecipes() async {
    final user = widget.user;
    if (user == null) return;
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => SavedCommunityRecipesPage(user: user)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filteredRecipes = _filteredRecipes;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Community recipes'),
        actions: [
          if (widget.user != null)
            IconButton(
              tooltip: 'Saved community recipes',
              onPressed: _openSavedRecipes,
              icon: const Icon(Icons.bookmarks_outlined),
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
          ? Center(child: Text(_errorMessage!, textAlign: TextAlign.center))
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
                  child: TextField(
                    controller: _filterController,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      labelText: 'Search community recipes by name',
                      hintText: 'E.g. chocolate cake',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _filterController.text.isEmpty
                          ? null
                          : IconButton(
                              tooltip: 'Clear search',
                              onPressed: () {
                                _filterController.clear();
                                setState(() {});
                              },
                              icon: const Icon(Icons.clear),
                            ),
                    ),
                  ),
                ),
                Expanded(
                  child: _recipes.isEmpty
                      ? const Center(
                          child: Text(
                            'No public recipes yet.',
                            textAlign: TextAlign.center,
                          ),
                        )
                      : filteredRecipes.isEmpty
                      ? const Center(
                          child: Text(
                            'No community recipe matches this name.',
                            textAlign: TextAlign.center,
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                          itemCount: filteredRecipes.length,
                          itemBuilder: (_, index) => CommunityRecipeCard(
                            recipe: filteredRecipes[index],
                            user: widget.user,
                          ),
                        ),
                ),
              ],
            ),
    );
  }
}

class CommunityRecipeCard extends StatefulWidget {
  const CommunityRecipeCard({
    required this.recipe,
    this.user,
    this.onSavedChanged,
    super.key,
  });

  final PublicRecipe recipe;
  final AppUser? user;
  final ValueChanged<bool>? onSavedChanged;

  @override
  State<CommunityRecipeCard> createState() => _CommunityRecipeCardState();
}

class _CommunityRecipeCardState extends State<CommunityRecipeCard> {
  final _repository = const SavedCommunityRecipeRepository();
  var _isSaved = false;
  var _isUpdating = false;

  @override
  void initState() {
    super.initState();
    _loadSavedState();
  }

  Future<void> _loadSavedState() async {
    final user = widget.user;
    if (user == null) return;
    final isSaved = await _repository.isSaved(
      userId: user.id,
      publicRecipeId: widget.recipe.id,
    );
    if (mounted) setState(() => _isSaved = isSaved);
  }

  Future<void> _toggleSaved() async {
    final user = widget.user;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sign in to save community recipes.')),
      );
      return;
    }
    setState(() => _isUpdating = true);
    try {
      if (_isSaved) {
        await _repository.remove(
          userId: user.id,
          publicRecipeId: widget.recipe.id,
        );
      } else {
        await _repository.save(userId: user.id, recipe: widget.recipe);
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
      margin: const EdgeInsets.only(bottom: 16),
      child: ExpansionTile(
        leading: const CircleAvatar(child: Icon(Icons.public)),
        title: Text(widget.recipe.title),
        subtitle: Text('By ${widget.recipe.authorName}'),
        trailing: IconButton(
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
            child: Text(widget.recipe.ingredients),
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
            child: Text(widget.recipe.instructions),
          ),
        ],
      ),
    );
  }
}
