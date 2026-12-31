import 'dart:io';

import 'package:flutter/material.dart';

import '../../../../models/app_user.dart';
import '../../../../models/public_recipe.dart';
import '../../../../models/user_recipe.dart';
import '../../../../repositories/public_recipe_repository.dart';
import '../../../../repositories/recipe_image_repository.dart';
import '../../../../repositories/user_recipe_repository.dart';
import '../widgets/recipe_image_picker.dart';

/// Shared editor for a local recipe and its public community publication.
class EditUserRecipePage extends StatefulWidget {
  const EditUserRecipePage({
    this.recipe,
    this.publicRecipe,
    required this.user,
    super.key,
  }) : assert((recipe == null) != (publicRecipe == null));

  final UserRecipe? recipe;
  final PublicRecipe? publicRecipe;
  final AppUser user;

  @override
  State<EditUserRecipePage> createState() => _EditUserRecipePageState();
}

class _EditUserRecipePageState extends State<EditUserRecipePage> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _ingredientsController = TextEditingController();
  final _instructionsController = TextEditingController();
  final _localRepository = const UserRecipeRepository();
  final _publicRepository = PublicRecipeRepository();
  final _imageRepository = RecipeImageRepository();
  var _isSaving = false;
  var _isPublic = true;
  String? _imagePath;
  String? _errorMessage;

  String get _initialTitle =>
      widget.recipe?.title ?? widget.publicRecipe!.title;
  String get _initialIngredients =>
      widget.recipe?.ingredients ?? widget.publicRecipe!.ingredients;
  String get _initialInstructions =>
      widget.recipe?.instructions ?? widget.publicRecipe!.instructions;
  String get _initialImageUrl =>
      widget.recipe?.imageUrl ?? widget.publicRecipe!.imageUrl;
  String? get _initialImagePath => widget.recipe?.imagePath;

  @override
  void initState() {
    super.initState();
    _titleController.text = _initialTitle;
    _ingredientsController.text = _initialIngredients;
    _instructionsController.text = _initialInstructions;
    _imagePath = _initialImagePath;
    _isPublic = widget.recipe?.isPublic ?? true;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _ingredientsController.dispose();
    _instructionsController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    try {
      final title = _titleController.text.trim();
      final ingredients = _ingredientsController.text.trim();
      final instructions = _instructionsController.text.trim();
      final imageChanged = _imagePath != _initialImagePath;
      final imageUrl = imageChanged && _imagePath != null
          ? await _imageRepository.upload(filePath: _imagePath!)
          : _initialImageUrl;

      final localRecipe = widget.recipe;
      final publicRecipe = widget.publicRecipe;
      if (localRecipe != null) {
        await _localRepository.updateById(
          userId: widget.user.id,
          recipeId: localRecipe.id,
          title: title,
          ingredients: ingredients,
          instructions: instructions,
          imagePath: imageChanged ? _imagePath : null,
          imageUrl: imageUrl,
          isPublic: _isPublic,
        );
        if (localRecipe.publicRecipeId != null) {
          await _publicRepository.update(
            recipeId: localRecipe.publicRecipeId!,
            author: widget.user,
            title: title,
            ingredients: ingredients,
            instructions: instructions,
            imageUrl: imageUrl,
          );
          if (localRecipe.isPublic != _isPublic) {
            await _publicRepository.setVisibility(
              recipeId: localRecipe.publicRecipeId!,
              author: widget.user,
              isPublic: _isPublic,
            );
          }
        }
      } else {
        await _publicRepository.update(
          recipeId: publicRecipe!.id,
          author: widget.user,
          title: title,
          ingredients: ingredients,
          instructions: instructions,
          imageUrl: imageUrl,
        );
        await _publicRepository.setVisibility(
          recipeId: publicRecipe.id,
          author: widget.user,
          isPublic: _isPublic,
        );
        await _updateMatchingLocalCopy(
          publicRecipe,
          title: title,
          ingredients: ingredients,
          instructions: instructions,
          imageChanged: imageChanged,
          imageUrl: imageUrl,
        );
      }
      if (mounted) Navigator.of(context).pop(true);
    } on PublicRecipeException catch (error) {
      if (mounted) setState(() => _errorMessage = error.message);
    } on RecipeImageException catch (error) {
      if (mounted) setState(() => _errorMessage = error.message);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _updateMatchingLocalCopy(
    PublicRecipe publicRecipe, {
    required String title,
    required String ingredients,
    required String instructions,
    required bool imageChanged,
    required String imageUrl,
  }) async {
    final localRecipes = await _localRepository.getAll(userId: widget.user.id);
    UserRecipe? localRecipe;
    for (final candidate in localRecipes) {
      if (candidate.publicRecipeId == publicRecipe.id ||
          (candidate.title == publicRecipe.title &&
              candidate.ingredients == publicRecipe.ingredients &&
              candidate.instructions == publicRecipe.instructions)) {
        localRecipe = candidate;
        break;
      }
    }
    if (localRecipe == null) return;
    await _localRepository.updateById(
      userId: widget.user.id,
      recipeId: localRecipe.id,
      title: title,
      ingredients: ingredients,
      instructions: instructions,
      imagePath: imageChanged ? _imagePath : null,
      imageUrl: imageUrl,
      isPublic: _isPublic,
    );
  }

  Future<void> _pickImage() async {
    final path = await showRecipeImagePicker(context);
    if (path != null && mounted) setState(() => _imagePath = path);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Edit recipe')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            TextFormField(
              controller: _titleController,
              decoration: const InputDecoration(labelText: 'Recipe name'),
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Enter a recipe name.'
                  : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _ingredientsController,
              minLines: 4,
              maxLines: 8,
              decoration: const InputDecoration(
                labelText: 'Ingredients',
                alignLabelWithHint: true,
              ),
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Add the ingredients.'
                  : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _instructionsController,
              minLines: 6,
              maxLines: 12,
              decoration: const InputDecoration(
                labelText: 'Preparation method',
                alignLabelWithHint: true,
              ),
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Add the preparation method.'
                  : null,
            ),
            const SizedBox(height: 16),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              value: _isPublic,
              onChanged: _isSaving
                  ? null
                  : (value) => setState(() => _isPublic = value),
              title: const Text('Publish to community'),
              subtitle: Text(
                _isPublic
                    ? 'Other users can see this recipe.'
                    : 'This recipe will be private in My recipes.',
              ),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _isSaving ? null : _pickImage,
              icon: const Icon(Icons.image_outlined),
              label: Text(
                _imagePath == null ? 'Add recipe image' : 'Change image',
              ),
            ),
            if (_imagePath != null) ...[
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.file(
                  File(_imagePath!),
                  height: 180,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              ),
            ] else if (_initialImageUrl.isNotEmpty) ...[
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.network(
                  _initialImageUrl,
                  height: 180,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              ),
            ],
            if (_errorMessage != null) ...[
              const SizedBox(height: 16),
              Text(
                _errorMessage!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _isSaving ? null : _save,
              icon: _isSaving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save_outlined),
              label: const Text('Save changes'),
            ),
          ],
        ),
      ),
    );
  }
}
