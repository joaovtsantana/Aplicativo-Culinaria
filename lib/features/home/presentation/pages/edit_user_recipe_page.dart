import 'dart:io';

import 'package:flutter/material.dart';

import '../../../../models/app_user.dart';
import '../../../../models/user_recipe.dart';
import '../../../../repositories/public_recipe_repository.dart';
import '../../../../repositories/recipe_image_repository.dart';
import '../../../../repositories/user_recipe_repository.dart';
import '../widgets/recipe_image_picker.dart';

class EditUserRecipePage extends StatefulWidget {
  const EditUserRecipePage({
    required this.recipe,
    required this.user,
    super.key,
  });

  final UserRecipe recipe;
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
  String? _imagePath;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _titleController.text = widget.recipe.title;
    _ingredientsController.text = widget.recipe.ingredients;
    _instructionsController.text = widget.recipe.instructions;
    _imagePath = widget.recipe.imagePath;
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
      final imageUrl =
          _imagePath == null || _imagePath == widget.recipe.imagePath
          ? widget.recipe.imageUrl
          : await _imageRepository.upload(filePath: _imagePath!);

      await _localRepository.updateById(
        userId: widget.user.id,
        recipeId: widget.recipe.id,
        title: title,
        ingredients: ingredients,
        instructions: instructions,
        imagePath: _imagePath,
        imageUrl: imageUrl,
      );

      if (widget.recipe.publicRecipeId != null) {
        await _publicRepository.update(
          recipeId: widget.recipe.publicRecipeId!,
          author: widget.user,
          title: title,
          ingredients: ingredients,
          instructions: instructions,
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
