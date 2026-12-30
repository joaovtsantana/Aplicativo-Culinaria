import 'dart:io';

import 'package:flutter/material.dart';

import '../../../../models/app_user.dart';
import '../../../../repositories/public_recipe_repository.dart';
import '../../../../repositories/recipe_image_repository.dart';
import '../../../../repositories/user_recipe_repository.dart';
import '../widgets/recipe_image_picker.dart';

class CreateRecipePage extends StatefulWidget {
  const CreateRecipePage({required this.user, super.key});

  final AppUser user;

  @override
  State<CreateRecipePage> createState() => _CreateRecipePageState();
}

class _CreateRecipePageState extends State<CreateRecipePage> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _ingredientsController = TextEditingController();
  final _instructionsController = TextEditingController();
  final _repository = const UserRecipeRepository();
  final _publicRepository = PublicRecipeRepository();
  final _imageRepository = RecipeImageRepository();
  var _isSaving = false;
  var _isPublic = true;
  String? _imagePath;
  String? _errorMessage;

  @override
  void dispose() {
    _titleController.dispose();
    _ingredientsController.dispose();
    _instructionsController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);
    try {
      final recipe = await _repository.create(
        userId: widget.user.id,
        title: _titleController.text,
        ingredients: _ingredientsController.text,
        instructions: _instructionsController.text,
        imagePath: _imagePath,
        isPublic: _isPublic,
      );
      if (!_isPublic) {
        if (mounted) Navigator.of(context).pop(true);
        return;
      }
      final imageUrl = _imagePath == null
          ? ''
          : await _imageRepository.upload(filePath: _imagePath!);
      final publicRecipe = await _publicRepository.publish(
        recipe: recipe,
        author: widget.user,
        imageUrl: imageUrl,
      );
      await _repository.setPublication(
        userId: widget.user.id,
        recipeId: recipe.id,
        publicRecipeId: publicRecipe.id,
        imageUrl: imageUrl,
      );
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
      appBar: AppBar(title: const Text('Create recipe')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            TextFormField(
              controller: _titleController,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Recipe name',
                hintText: 'E.g. Family chocolate cake',
              ),
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Enter a recipe name.'
                  : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _ingredientsController,
              textCapitalization: TextCapitalization.sentences,
              minLines: 4,
              maxLines: 8,
              decoration: const InputDecoration(
                labelText: 'Ingredients',
                hintText: 'Write one ingredient per line',
                alignLabelWithHint: true,
              ),
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Add the ingredients.'
                  : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _instructionsController,
              textCapitalization: TextCapitalization.sentences,
              minLines: 6,
              maxLines: 12,
              decoration: const InputDecoration(
                labelText: 'Preparation method',
                hintText: 'Describe the preparation steps',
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
                    ? 'Other users will be able to see this recipe.'
                    : 'This recipe will remain private in My recipes.',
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
            ],
            const SizedBox(height: 24),
            if (_errorMessage != null) ...[
              Text(
                _errorMessage!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
              const SizedBox(height: 12),
            ],
            FilledButton.icon(
              onPressed: _isSaving ? null : _save,
              icon: _isSaving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save_outlined),
              label: const Text('Save recipe'),
            ),
          ],
        ),
      ),
    );
  }
}
