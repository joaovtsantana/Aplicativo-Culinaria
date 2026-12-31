import 'package:flutter/material.dart';

import 'dart:io';

import '../../../../models/app_user.dart';
import '../../../../models/public_recipe.dart';
import '../../../../models/user_recipe.dart';
import '../../../../repositories/public_recipe_repository.dart';
import '../../../../repositories/recipe_image_repository.dart';
import '../../../../repositories/user_recipe_repository.dart';
import 'create_recipe_page.dart';
import 'edit_user_recipe_page.dart';
import 'public_recipes_page.dart';

class MyRecipesPage extends StatefulWidget {
  const MyRecipesPage({required this.user, super.key});

  final AppUser user;

  @override
  State<MyRecipesPage> createState() => _MyRecipesPageState();
}

class _MyRecipesPageState extends State<MyRecipesPage> {
  final _repository = const UserRecipeRepository();
  final _publicRepository = PublicRecipeRepository();
  final _imageRepository = RecipeImageRepository();
  var _recipes = const <UserRecipe>[];
  var _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadRecipes();
  }

  Future<void> _loadRecipes() async {
    var recipes = await _repository.getAll(userId: widget.user.id);
    await _syncPublicRecipes(recipes);
    recipes = await _repository.getAll(userId: widget.user.id);
    if (!mounted) return;
    setState(() {
      _recipes = recipes;
      _isLoading = false;
    });
  }

  Future<void> _syncPublicRecipes(List<UserRecipe> recipes) async {
    try {
      final publicRecipes = await _publicRepository.getAll();
      for (final recipe in recipes) {
        if (!recipe.isPublic) {
          if (recipe.publicRecipeId != null) {
            await _publicRepository.setVisibility(
              recipeId: recipe.publicRecipeId!,
              author: widget.user,
              isPublic: false,
            );
          }
          continue;
        }
        if (recipe.publicRecipeId != null) {
          await _publicRepository.update(
            recipeId: recipe.publicRecipeId!,
            author: widget.user,
            title: recipe.title,
            ingredients: recipe.ingredients,
            instructions: recipe.instructions,
            imageUrl: recipe.imageUrl,
          );
          await _publicRepository.setVisibility(
            recipeId: recipe.publicRecipeId!,
            author: widget.user,
            isPublic: true,
          );
          continue;
        }

        PublicRecipe? publicRecipe;
        for (final candidate in publicRecipes) {
          if (candidate.authorKey == widget.user.email &&
              candidate.title == recipe.title &&
              candidate.ingredients == recipe.ingredients &&
              candidate.instructions == recipe.instructions) {
            publicRecipe = candidate;
            break;
          }
        }

        var imageUrl = recipe.imageUrl;
        if (imageUrl.isEmpty && recipe.imagePath != null) {
          imageUrl = await _imageRepository.upload(filePath: recipe.imagePath!);
        }
        final published =
            publicRecipe ??
            await _publicRepository.publish(
              recipe: recipe,
              author: widget.user,
              imageUrl: imageUrl,
            );
        if (publicRecipe != null &&
            (imageUrl != publicRecipe.imageUrl ||
                publicRecipe.authorUsername != widget.user.username)) {
          await _publicRepository.update(
            recipeId: publicRecipe.id,
            author: widget.user,
            title: recipe.title,
            ingredients: recipe.ingredients,
            instructions: recipe.instructions,
            imageUrl: imageUrl,
          );
        }
        await _repository.setPublication(
          userId: widget.user.id,
          recipeId: recipe.id,
          publicRecipeId: published.id,
          imageUrl: imageUrl,
        );
      }
    } on PublicRecipeException {
      // The local list remains available if Supabase is temporarily offline.
    }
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

  Future<void> _editRecipe(UserRecipe recipe) async {
    final updated = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => EditUserRecipePage(recipe: recipe, user: widget.user),
      ),
    );
    if (updated == true) _loadRecipes();
  }

  Future<void> _replyToComments(UserRecipe recipe) async {
    final publicRecipeId = recipe.publicRecipeId;
    if (publicRecipeId == null) return;
    final publicRecipe = PublicRecipe(
      id: publicRecipeId,
      authorKey: widget.user.email,
      authorName: widget.user.name,
      title: recipe.title,
      ingredients: recipe.ingredients,
      instructions: recipe.instructions,
      createdAt: recipe.createdAt,
      imageUrl: recipe.imageUrl,
    );
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => RecipeFeedbackSheet(
        recipe: publicRecipe,
        user: widget.user,
        isOwner: true,
        ownerReplyOnly: true,
      ),
    );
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
                onEdit: () => _editRecipe(_recipes[index]),
                onReply: _recipes[index].publicRecipeId == null
                    ? null
                    : () => _replyToComments(_recipes[index]),
                onDelete: () => _deleteRecipe(_recipes[index]),
              ),
            ),
    );
  }
}

class _UserRecipeCard extends StatelessWidget {
  const _UserRecipeCard({
    required this.recipe,
    required this.onEdit,
    required this.onReply,
    required this.onDelete,
  });

  final UserRecipe recipe;
  final VoidCallback onEdit;
  final VoidCallback? onReply;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: ExpansionTile(
        leading: const CircleAvatar(child: Icon(Icons.restaurant_menu)),
        title: Text(recipe.title),
        subtitle: Text(
          recipe.isPublic
              ? 'Public recipe · tap to view ingredients and preparation'
              : 'Private recipe · tap to view ingredients and preparation',
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: 'Edit recipe',
              onPressed: onEdit,
              icon: const Icon(Icons.edit_outlined),
            ),
            IconButton(
              tooltip: 'Reply to comments',
              onPressed: onReply,
              icon: const Icon(Icons.reply_outlined),
            ),
            IconButton(
              tooltip: 'Delete recipe',
              onPressed: onDelete,
              icon: const Icon(Icons.delete_outline),
            ),
          ],
        ),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          if (recipe.imagePath != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.file(
                File(recipe.imagePath!),
                height: 180,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
            )
          else if (recipe.imageUrl.isNotEmpty)
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.network(
                recipe.imageUrl,
                height: 180,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
            ),
          if (recipe.imagePath != null || recipe.imageUrl.isNotEmpty)
            const SizedBox(height: 16),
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
