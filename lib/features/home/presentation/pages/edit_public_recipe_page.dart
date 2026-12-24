import 'package:flutter/material.dart';

import '../../../../models/app_user.dart';
import '../../../../models/public_recipe.dart';
import '../../../../repositories/public_recipe_repository.dart';
import '../../../../repositories/user_recipe_repository.dart';

class EditPublicRecipePage extends StatefulWidget {
  const EditPublicRecipePage({required this.recipe, required this.user, super.key});

  final PublicRecipe recipe;
  final AppUser user;

  @override
  State<EditPublicRecipePage> createState() => _EditPublicRecipePageState();
}

class _EditPublicRecipePageState extends State<EditPublicRecipePage> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _ingredientsController = TextEditingController();
  final _instructionsController = TextEditingController();
  final _publicRepository = PublicRecipeRepository();
  final _localRepository = const UserRecipeRepository();
  var _isSaving = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _titleController.text = widget.recipe.title;
    _ingredientsController.text = widget.recipe.ingredients;
    _instructionsController.text = widget.recipe.instructions;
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
      await _publicRepository.update(
        recipeId: widget.recipe.id,
        author: widget.user,
        title: _titleController.text,
        ingredients: _ingredientsController.text,
        instructions: _instructionsController.text,
      );
      await _localRepository.updateMatching(
        userId: widget.user.id,
        oldTitle: widget.recipe.title,
        oldIngredients: widget.recipe.ingredients,
        oldInstructions: widget.recipe.instructions,
        title: _titleController.text,
        ingredients: _ingredientsController.text,
        instructions: _instructionsController.text,
      );
      if (mounted) Navigator.of(context).pop(true);
    } on PublicRecipeException catch (error) {
      if (mounted) setState(() => _errorMessage = error.message);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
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
