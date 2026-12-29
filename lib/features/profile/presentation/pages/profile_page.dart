import 'dart:io';

import 'package:flutter/material.dart';

import '../../../../models/app_user.dart';
import '../../../../models/user_recipe.dart';
import '../../../../repositories/auth_repository.dart';
import '../../../../repositories/user_recipe_repository.dart';
import '../../../auth/presentation/pages/auth_page.dart';
import '../../../home/presentation/pages/my_recipes_page.dart';
import '../../../home/presentation/widgets/recipe_image_picker.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key, this.user});

  final AppUser? user;

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final _recipeRepository = const UserRecipeRepository();
  String? _profileImagePath;
  var _recipes = const <UserRecipe>[];
  var _isLoadingRecipes = true;
  var _isUploadingImage = false;

  @override
  void initState() {
    super.initState();
    _profileImagePath = widget.user?.profileImagePath;
    _loadRecipes();
  }

  Future<void> _loadRecipes() async {
    final user = widget.user;
    if (user == null) {
      if (mounted) setState(() => _isLoadingRecipes = false);
      return;
    }
    final recipes = await _recipeRepository.getAll(userId: user.id);
    if (!mounted) return;
    setState(() {
      _recipes = recipes;
      _isLoadingRecipes = false;
    });
  }

  Future<void> _changeProfileImage() async {
    final user = widget.user;
    if (user == null) return;
    final path = await showRecipeImagePicker(context);
    if (path == null || !mounted) return;
    setState(() => _isUploadingImage = true);
    try {
      await const AuthRepository().updateProfileImagePath(
        userId: user.id,
        imagePath: path,
      );
      if (mounted) setState(() => _profileImagePath = path);
    } finally {
      if (mounted) setState(() => _isUploadingImage = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final name = widget.user?.name ?? 'Guest';
    final email = widget.user?.email ?? 'No account signed in';
    final imagePath = _profileImagePath;

    return Scaffold(
      appBar: AppBar(title: const Text('My profile')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Center(
            child: Stack(
              alignment: Alignment.bottomRight,
              children: [
                CircleAvatar(
                  radius: 56,
                  backgroundColor: Theme.of(context)
                      .colorScheme
                      .primaryContainer,
                  backgroundImage: imagePath == null
                      ? null
                      : FileImage(File(imagePath)),
                  child: imagePath == null
                      ? Icon(
                          Icons.person,
                          size: 56,
                          color: Theme.of(context)
                              .colorScheme
                              .onPrimaryContainer,
                        )
                      : null,
                ),
                if (widget.user != null)
                  FloatingActionButton.small(
                    heroTag: 'profile-image-button',
                    onPressed: _isUploadingImage ? null : _changeProfileImage,
                    child: _isUploadingImage
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.camera_alt_outlined),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Text(
            name,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 6),
          Text(
            email,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          if (widget.user != null) ...[
            const SizedBox(height: 4),
            Text(
              '@${widget.user!.username}',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
          const SizedBox(height: 24),
          Card(
            child: ListTile(
              leading: const Icon(Icons.menu_book_outlined),
              title: const Text('My recipes'),
              subtitle: Text(
                _isLoadingRecipes
                    ? 'Loading recipes...'
                    : '${_recipes.length} ${_recipes.length == 1 ? 'recipe' : 'recipes'} created',
              ),
              trailing: CircleAvatar(child: Text('${_recipes.length}')),
              enabled: widget.user != null,
              onTap: widget.user == null
                  ? null
                  : () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => MyRecipesPage(user: widget.user!),
                      ),
                    ),
            ),
          ),
          const SizedBox(height: 16),
          if (_isLoadingRecipes)
            const Center(child: CircularProgressIndicator())
          else if (_recipes.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: Text('You have not created any recipes yet.'),
              ),
            )
          else
            const SizedBox.shrink(),
          const SizedBox(height: 16),
          Card(
            child: ListTile(
              leading: const Icon(Icons.email_outlined),
              title: const Text('Email'),
              subtitle: Text(email),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading: const Icon(Icons.lock_outline),
              title: const Text('Change password'),
              subtitle: const Text('Update your account password'),
              trailing: const Icon(Icons.chevron_right),
              enabled: widget.user != null,
              onTap: widget.user == null
                  ? null
                  : () => _openChangePassword(context),
            ),
          ),
          if (widget.user != null) ...[
            const SizedBox(height: 12),
            Card(
              child: ListTile(
                leading: Icon(
                  Icons.logout,
                  color: Theme.of(context).colorScheme.error,
                ),
                title: const Text('Sign out'),
                onTap: () => _signOut(context),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _openChangePassword(BuildContext context) async {
    final changed = await showDialog<bool>(
      context: context,
      builder: (_) => _ChangePasswordDialog(userId: widget.user!.id),
    );
    if (changed == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Password changed successfully.')),
      );
    }
  }

  Future<void> _signOut(BuildContext context) async {
    await const AuthRepository().clearRememberedUser();
    if (!context.mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const AuthPage()),
      (_) => false,
    );
  }
}

class _ChangePasswordDialog extends StatefulWidget {
  const _ChangePasswordDialog({required this.userId});

  final int userId;

  @override
  State<_ChangePasswordDialog> createState() => _ChangePasswordDialogState();
}

class _ChangePasswordDialogState extends State<_ChangePasswordDialog> {
  final _formKey = GlobalKey<FormState>();
  final _currentPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmationController = TextEditingController();
  final _authRepository = const AuthRepository();
  String? _errorMessage;
  var _isLoading = false;

  @override
  void dispose() {
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmationController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      await _authRepository.changePassword(
        userId: widget.userId,
        currentPassword: _currentPasswordController.text,
        newPassword: _newPasswordController.text,
      );
      if (mounted) Navigator.of(context).pop(true);
    } on AuthException catch (error) {
      if (mounted) setState(() => _errorMessage = error.message);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Change password'),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _currentPasswordController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Current password',
                ),
                validator: (value) => value == null || value.isEmpty
                    ? 'Enter your current password.'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _newPasswordController,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'New password'),
                validator: (value) => value == null || value.length < 6
                    ? 'Use at least 6 characters.'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _confirmationController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Confirm new password',
                ),
                validator: (value) => value != _newPasswordController.text
                    ? 'Passwords do not match.'
                    : null,
              ),
              if (_errorMessage != null) ...[
                const SizedBox(height: 12),
                Text(
                  _errorMessage!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isLoading ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _isLoading ? null : _submit,
          child: _isLoading
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Save'),
        ),
      ],
    );
  }
}
