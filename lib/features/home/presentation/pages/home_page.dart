import 'dart:io';

import 'package:flutter/material.dart';

import '../../../../repositories/recipe_repository.dart';
import '../../../../repositories/auth_repository.dart';
import '../../../../services/spoonacular_service.dart';
import '../../../../models/recipe.dart';
import '../../../../models/app_user.dart';
import '../../../profile/presentation/pages/profile_page.dart';
import '../../../auth/presentation/pages/auth_page.dart';
import '../../../../repositories/profile_repository.dart';
import 'create_recipe_page.dart';
import 'my_recipes_page.dart';
import 'public_recipes_page.dart';
import 'recipe_detail_page.dart';
import 'saved_recipes_page.dart';
import 'kitchen_timer_page.dart';
import '../widgets/recipe_card.dart';

class HomePage extends StatefulWidget {
  HomePage({super.key, this.user, RecipeRepository? recipeRepository})
    : recipeRepository =
          recipeRepository ??
          SpoonacularRecipeRepository(service: SpoonacularService());

  final RecipeRepository recipeRepository;
  final AppUser? user;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _searchController = TextEditingController();
  final _nameFilterController = TextEditingController();
  var _recipes = const <Recipe>[];
  var _isLoading = false;
  var _hasSearched = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _syncPublicProfile();
  }

  Future<void> _syncPublicProfile() async {
    final user = widget.user;
    if (user == null) return;
    try {
      await ProfileRepository().sync(user);
    } on ProfileException {
      // Profile sync should not prevent the local app from opening offline.
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _nameFilterController.dispose();
    super.dispose();
  }

  List<Recipe> get _filteredRecipes {
    final filter = _nameFilterController.text.trim().toLowerCase();
    if (filter.isEmpty) return _recipes;
    return _recipes
        .where((recipe) => recipe.title.toLowerCase().contains(filter))
        .toList();
  }

  Future<void> _search() async {
    final query = _searchController.text.trim();
    if (query.isEmpty) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final recipes = await widget.recipeRepository.search(query);
      if (!mounted) return;
      setState(() {
        _recipes = recipes;
        _hasSearched = true;
      });
    } on SpoonacularException catch (error) {
      if (!mounted) return;
      setState(() => _errorMessage = error.message);
    } catch (error) {
      if (!mounted) return;
      final errorText = error.toString();
      final isNetworkError =
          errorText.contains('SocketException') ||
          errorText.contains('Failed host lookup') ||
          errorText.contains('Network is unreachable');
      setState(
        () => _errorMessage = isNetworkError
            ? 'No connection to Spoonacular. Check the internet connection on your device or emulator.'
            : 'Unable to complete the search: $errorText',
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: Builder(
          builder: (context) => IconButton(
            tooltip: 'Open menu',
            icon: const Icon(Icons.menu),
            onPressed: () => Scaffold.of(context).openDrawer(),
          ),
        ),
        title: const Text('Search recipes'),
      ),
      drawer: Drawer(
        child: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: EdgeInsets.zero,
                  children: [
                    DrawerHeader(
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.primaryContainer,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (widget.user == null)
                            const CircleAvatar(
                              radius: 36,
                              child: Icon(Icons.restaurant_menu, size: 38),
                            )
                          else
                            CircleAvatar(
                              radius: 36,
                              child: widget.user!.profileImagePath == null
                                  ? const Icon(Icons.person, size: 38)
                                  : ClipOval(
                                      child: Image.file(
                                        File(widget.user!.profileImagePath!),
                                        width: 72,
                                        height: 72,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, __, ___) =>
                                            const Icon(Icons.person, size: 38),
                                      ),
                                    ),
                            ),
                          const SizedBox(height: 12),
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 150),
                            child: Text(
                              widget.user == null
                                  ? 'Recipe Finder'
                                  : widget.user!.username,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodyLarge,
                            ),
                          ),
                        ],
                      ),
                    ),
                    ListTile(
                      leading: const Icon(Icons.account_circle_outlined),
                      title: const Text('My profile'),
                      onTap: () {
                        Navigator.of(context).pop();
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => ProfilePage(user: widget.user),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 16),
                    if (widget.user != null)
                      ListTile(
                        leading: const Icon(Icons.bookmarks_outlined),
                        title: const Text('Saved recipes'),
                        onTap: () {
                          Navigator.of(context).pop();
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) =>
                                  SavedRecipesPage(user: widget.user!),
                            ),
                          );
                        },
                      ),
                    if (widget.user != null)
                      ListTile(
                        leading: const Icon(Icons.menu_book_outlined),
                        title: const Text('My recipes'),
                        onTap: () {
                          Navigator.of(context).pop();
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => MyRecipesPage(user: widget.user!),
                            ),
                          );
                        },
                      ),
                    ListTile(
                      leading: const Icon(Icons.public),
                      title: const Text('Community recipes'),
                      onTap: () {
                        Navigator.of(context).pop();
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) =>
                                PublicRecipesPage(user: widget.user),
                          ),
                        );
                      },
                    ),
                    ListTile(
                      leading: const Icon(Icons.timer_outlined),
                      title: const Text('Kitchen timer'),
                      onTap: () {
                        Navigator.of(context).pop();
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const KitchenTimerPage(),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
              if (widget.user != null)
                ListTile(
                  leading: Icon(
                    Icons.logout,
                    color: Theme.of(context).colorScheme.error,
                  ),
                  title: const Text('Log out'),
                  onTap: () async {
                    Navigator.of(context).pop();
                    await const AuthRepository().clearRememberedUser();
                    if (!mounted) return;
                    Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute(builder: (_) => const AuthPage()),
                      (_) => false,
                    );
                  },
                ),
            ],
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        children: [
          Text(
            'Find a recipe',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 8),
          const Text('Enter a dish or ingredient to get started.'),
          const SizedBox(height: 20),
          if (widget.user != null)
            FilledButton.icon(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => CreateRecipePage(user: widget.user!),
                  ),
                );
              },
              icon: const Icon(Icons.add),
              label: const Text('Create your own recipe'),
            ),
          if (widget.user != null) const SizedBox(height: 20),
          TextField(
            controller: _searchController,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _search(),
            decoration: InputDecoration(
              hintText: 'E.g. pasta, chicken, chocolate',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: IconButton(
                onPressed: _isLoading ? null : _search,
                icon: const Icon(Icons.arrow_forward),
              ),
            ),
          ),
          const SizedBox(height: 24),
          if (_recipes.isNotEmpty) ...[
            TextField(
              controller: _nameFilterController,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                labelText: 'Filter recipes by name',
                hintText: 'E.g. pasta',
                prefixIcon: const Icon(Icons.filter_list),
                suffixIcon: _nameFilterController.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear filter',
                        onPressed: () {
                          _nameFilterController.clear();
                          setState(() {});
                        },
                        icon: const Icon(Icons.clear),
                      ),
              ),
            ),
            const SizedBox(height: 20),
          ],
          if (_isLoading)
            const Center(child: CircularProgressIndicator())
          else if (_errorMessage != null)
            _MessageCard(message: _errorMessage!, icon: Icons.error_outline)
          else if (_recipes.isNotEmpty && _filteredRecipes.isEmpty)
            const _MessageCard(
              message: 'No recipe matches this name filter.',
              icon: Icons.filter_list_off,
            )
          else if (_recipes.isEmpty && _hasSearched)
            const _MessageCard(
              message: 'No recipes found.',
              icon: Icons.search_off,
            )
          else if (_recipes.isEmpty)
            const _MessageCard(
              message: 'Your search results will appear here.',
              icon: Icons.restaurant_menu,
            )
          else
            ..._filteredRecipes.map(
              (recipe) => Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: RecipeCard(
                  recipe: recipe,
                  userId: widget.user?.id,
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => RecipeDetailPage(recipe: recipe),
                      ),
                    );
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _MessageCard extends StatelessWidget {
  const _MessageCard({required this.message, required this.icon});

  final String message;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Icon(icon, size: 44),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}
