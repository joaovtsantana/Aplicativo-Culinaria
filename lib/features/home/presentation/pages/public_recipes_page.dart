import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../models/app_user.dart';
import '../../../../models/public_recipe.dart';
import '../../../../models/public_profile.dart';
import '../../../../models/recipe_comment.dart';
import '../../../../repositories/public_recipe_repository.dart';
import '../../../../repositories/profile_repository.dart';
import '../../../../repositories/recipe_feedback_repository.dart';
import '../../../../repositories/saved_community_recipe_repository.dart';
import '../../../../repositories/user_recipe_repository.dart';
import 'saved_community_recipes_page.dart';
import 'edit_public_recipe_page.dart';
import 'public_profile_detail_page.dart';

class PublicRecipesPage extends StatefulWidget {
  const PublicRecipesPage({this.user, super.key});

  final AppUser? user;

  @override
  State<PublicRecipesPage> createState() => _PublicRecipesPageState();
}

class _PublicRecipesPageState extends State<PublicRecipesPage>
    with SingleTickerProviderStateMixin {
  final _repository = PublicRecipeRepository();
  final _filterController = TextEditingController();
  final _userFilterController = TextEditingController();
  final _profileRepository = ProfileRepository();
  late final TabController _tabController;
  late final RealtimeChannel _realtimeChannel;
  var _recipes = const <PublicRecipe>[];
  var _profiles = const <PublicProfile>[];
  var _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      if (mounted) setState(() {});
    });
    _loadRecipes();
    _subscribeToRecipeChanges();
  }

  List<PublicRecipe> get _filteredRecipes {
    final filter = _filterController.text.trim().toLowerCase();
    if (filter.isEmpty) return _recipes;
    return _recipes
        .where(
          (recipe) =>
              recipe.title.toLowerCase().contains(filter) ||
              recipe.authorUsername.toLowerCase().contains(filter) ||
              recipe.authorKey.toLowerCase().contains(filter),
        )
        .toList();
  }

  @override
  void dispose() {
    _filterController.dispose();
    _userFilterController.dispose();
    _tabController.dispose();
    Supabase.instance.client.removeChannel(_realtimeChannel);
    super.dispose();
  }

  void _subscribeToRecipeChanges() {
    _realtimeChannel = Supabase.instance.client
        .channel('public-recipes-realtime')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'public_recipes',
          callback: _handleRecipeChange,
        )
        .subscribe();
  }

  void _handleRecipeChange(PostgresChangePayload payload) {
    if (!mounted) return;
    final oldRecord = payload.oldRecord;
    final newRecord = payload.newRecord;
    setState(() {
      if (payload.eventType == PostgresChangeEvent.delete) {
        final deletedId = oldRecord['id']?.toString();
        _recipes = _recipes.where((recipe) => recipe.id != deletedId).toList();
        return;
      }

      final isPublic = newRecord['is_public'] == true;
      final recipeId = newRecord['id']?.toString();
      _recipes = _recipes.where((recipe) => recipe.id != recipeId).toList();
      if (isPublic) {
        _recipes = [PublicRecipe.fromJson(newRecord), ..._recipes];
      }
    });
  }

  Future<void> _loadRecipes() async {
    try {
      final recipes = await _repository.getAll();
      List<PublicProfile> profiles = const [];
      try {
        profiles = await _profileRepository.getAll();
      } on ProfileException {
        // Recipes remain available until the profiles table is configured.
      }
      if (!mounted) return;
      setState(() {
        _recipes = recipes;
        _profiles = profiles;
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

  List<PublicProfile> get _filteredUsers {
    final filter = _userFilterController.text.trim().toLowerCase();
    final users = _profiles;
    if (filter.isEmpty) return users;
    return users.where((profile) {
      return profile.username.toLowerCase().contains(filter) ||
          profile.displayName.toLowerCase().contains(filter);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Community recipes'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Recipes', icon: Icon(Icons.restaurant_menu)),
            Tab(text: 'Users', icon: Icon(Icons.people_outline)),
          ],
        ),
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
          : TabBarView(
              controller: _tabController,
              children: [_buildRecipesTab(), _buildUsersTab()],
            ),
    );
  }

  Widget _buildRecipesTab() {
    final filteredRecipes = _filteredRecipes;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
          child: TextField(
            controller: _filterController,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: 'Search community recipes by name or user',
              hintText: 'E.g. chocolate cake or joao_1234',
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
              ? const Center(child: Text('No public recipes yet.'))
              : filteredRecipes.isEmpty
              ? const Center(
                  child: Text('No community recipe matches this search.'),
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
    );
  }

  Widget _buildUsersTab() {
    final users = _filteredUsers;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
          child: TextField(
            controller: _userFilterController,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Search users by username',
              hintText: 'E.g. joao_1234',
              prefixIcon: Icon(Icons.person_search_outlined),
            ),
          ),
        ),
        Expanded(
          child: users.isEmpty
              ? const Center(child: Text('No users found.'))
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                  itemCount: users.length,
                  itemBuilder: (_, index) {
                    final profile = users[index];
                    final username = profile.username;
                    final isCurrentUser = profile.email == widget.user?.email;
                    final count = _recipes
                        .where(
                          (item) =>
                              item.authorUsername == username ||
                              item.authorKey == profile.email ||
                              (item.authorUsername.isEmpty &&
                                  item.authorKey.split('@').first == username),
                        )
                        .length;
                    return Card(
                      child: ListTile(
                        leading: const CircleAvatar(
                          child: Icon(Icons.person_outline),
                        ),
                        title: Text('@$username'),
                        subtitle: Text(
                          isCurrentUser
                              ? 'Your profile · $count recipes'
                              : '${profile.displayName} · $count recipes',
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        enabled: !isCurrentUser,
                        onTap: isCurrentUser
                            ? null
                            : () {
                                final recipes = _recipes
                                    .where(
                                      (item) =>
                                          item.authorUsername ==
                                              profile.username ||
                                          item.authorKey == profile.email ||
                                          (item.authorUsername.isEmpty &&
                                              item.authorKey.split('@').first ==
                                                  profile.username),
                                    )
                                    .toList();
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => PublicProfileDetailPage(
                                      profile: profile,
                                      recipes: recipes,
                                    ),
                                  ),
                                );
                              },
                      ),
                    );
                  },
                ),
        ),
      ],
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
  var _isOwner = false;
  var _ownerResolved = false;

  @override
  void initState() {
    super.initState();
    final user = widget.user;
    _isOwner = user != null && widget.recipe.authorKey == user.email;
    _loadSavedState();
    _loadOwnerState();
  }

  Future<void> _loadOwnerState() async {
    final user = widget.user;
    if (user == null) {
      if (mounted) setState(() => _ownerResolved = true);
      return;
    }
    if (widget.recipe.authorKey == user.email) {
      if (mounted) {
        setState(() {
          _isOwner = true;
          _ownerResolved = true;
        });
      }
      return;
    }
    final localRecipes = await const UserRecipeRepository().getAll(
      userId: user.id,
    );
    final isLocalRecipe = localRecipes.any(
      (recipe) =>
          recipe.title == widget.recipe.title &&
          recipe.ingredients == widget.recipe.ingredients &&
          recipe.instructions == widget.recipe.instructions,
    );
    if (mounted) {
      setState(() {
        _isOwner = isLocalRecipe;
        _ownerResolved = true;
      });
    }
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

  Future<void> _openFeedback() async {
    final user = widget.user;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sign in to rate and comment.')),
      );
      return;
    }
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => RecipeFeedbackSheet(
        recipe: widget.recipe,
        user: user,
        isOwner: _isOwner,
        ownerReplyOnly: _isOwner,
      ),
    );
  }

  Future<void> _editRecipe() async {
    final user = widget.user;
    if (user == null || !_isOwner) return;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => EditPublicRecipePage(recipe: widget.recipe, user: user),
      ),
    );
  }

  Widget _buildFeedbackActions() {
    if (!_ownerResolved) {
      return OutlinedButton.icon(
        onPressed: null,
        icon: const Icon(Icons.hourglass_empty),
        label: const Text('Checking recipe owner...'),
      );
    }
    if (_isOwner) {
      return Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          OutlinedButton.icon(
            onPressed: null,
            icon: const Icon(Icons.rate_review_outlined),
            label: const Text('Rate and comment'),
          ),
          FilledButton.tonalIcon(
            onPressed: _openFeedback,
            icon: const Icon(Icons.reply),
            label: const Text('Reply to comments'),
          ),
          OutlinedButton.icon(
            onPressed: _editRecipe,
            icon: const Icon(Icons.edit_outlined),
            label: const Text('Edit recipe'),
          ),
        ],
      );
    }
    return OutlinedButton.icon(
      onPressed: _openFeedback,
      icon: const Icon(Icons.rate_review_outlined),
      label: const Text('Rate and comment'),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: ExpansionTile(
        leading: const CircleAvatar(child: Icon(Icons.public)),
        title: Text(widget.recipe.title),
        subtitle: Text(
          widget.recipe.authorUsername.isEmpty
              ? 'By ${widget.recipe.authorName}'
              : 'By ${widget.recipe.authorName} (@${widget.recipe.authorUsername})',
        ),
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
          if (widget.recipe.imageUrl.isNotEmpty)
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.network(
                widget.recipe.imageUrl,
                height: 180,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
            ),
          if (widget.recipe.imageUrl.isNotEmpty) const SizedBox(height: 16),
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
          const SizedBox(height: 16),
          Align(
            alignment: Alignment.centerLeft,
            child: _buildFeedbackActions(),
          ),
        ],
      ),
    );
  }
}

class RecipeFeedbackSheet extends StatefulWidget {
  const RecipeFeedbackSheet({
    required this.recipe,
    required this.user,
    required this.isOwner,
    required this.ownerReplyOnly,
  });

  final PublicRecipe recipe;
  final AppUser user;
  final bool isOwner;
  final bool ownerReplyOnly;

  @override
  State<RecipeFeedbackSheet> createState() => _RecipeFeedbackSheetState();
}

class _RecipeFeedbackSheetState extends State<RecipeFeedbackSheet> {
  final _repository = RecipeFeedbackRepository();
  final _commentController = TextEditingController();
  var _rating = 0;
  var _average = 0.0;
  var _ratingCount = 0;
  var _comments = const <RecipeComment>[];
  var _isLoading = true;
  var _isSaving = false;
  String? _replyingTo;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadFeedback();
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _loadFeedback() async {
    try {
      final results = await Future.wait([
        _repository.getRatingSummary(recipeId: widget.recipe.id),
        _repository.getComments(recipeId: widget.recipe.id),
      ]);
      if (!mounted) return;
      final summary = results[0] as RecipeRatingSummary;
      setState(() {
        _average = summary.average;
        _ratingCount = summary.count;
        _comments = results[1] as List<RecipeComment>;
        _isLoading = false;
      });
    } on RecipeFeedbackException catch (error) {
      if (mounted) {
        setState(() {
          _errorMessage = error.message;
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _submit() async {
    if (_rating == 0 && _commentController.text.trim().isEmpty) return;
    setState(() => _isSaving = true);
    try {
      if (_rating > 0) {
        await _repository.saveRating(
          recipeId: widget.recipe.id,
          user: widget.user,
          rating: _rating,
        );
      }
      if (_commentController.text.trim().isNotEmpty &&
          (!widget.isOwner || _replyingTo != null)) {
        await _repository.addComment(
          recipeId: widget.recipe.id,
          user: widget.user,
          content: _commentController.text,
          parentId: _replyingTo,
        );
      }
      if (!mounted) return;
      _commentController.clear();
      setState(() => _replyingTo = null);
      await _loadFeedback();
    } on RecipeFeedbackException catch (error) {
      if (mounted) setState(() => _errorMessage = error.message);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  List<Widget> _buildCommentWidgets(RecipeComment comment) {
    final canReply =
        widget.ownerReplyOnly && comment.userKey != widget.user.email;
    return [
      ListTile(
        contentPadding: EdgeInsets.zero,
        leading: const CircleAvatar(child: Icon(Icons.person_outline)),
        title: Text(comment.userName),
        subtitle: Text(comment.content),
        trailing: canReply
            ? TextButton(
                onPressed: () => setState(() => _replyingTo = comment.id),
                child: const Text('Reply'),
              )
            : null,
      ),
      if (_replyingTo == comment.id && canReply)
        Padding(
          padding: const EdgeInsets.only(left: 48, bottom: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: TextField(
                  controller: _commentController,
                  minLines: 1,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    labelText: 'Write your reply',
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                tooltip: 'Publish reply',
                onPressed: _isSaving ? null : _submit,
                icon: _isSaving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.send),
              ),
            ],
          ),
        ),
      ..._comments
          .where((reply) => reply.parentId == comment.id)
          .map(
            (reply) => Padding(
              padding: const EdgeInsets.only(left: 48),
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.reply),
                title: Text(reply.userName),
                subtitle: Text(reply.content),
              ),
            ),
          ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          20,
          20,
          20 + MediaQuery.of(context).viewInsets.bottom,
        ),
        child: _isLoading
            ? const SizedBox(
                height: 180,
                child: Center(child: CircularProgressIndicator()),
              )
            : SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.ownerReplyOnly
                          ? 'Reply to comments'
                          : 'Reviews and comments',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    if (!widget.ownerReplyOnly) ...[
                      Text(
                        _ratingCount == 0
                            ? 'No ratings yet'
                            : '${_average.toStringAsFixed(1)} / 5 (${_ratingCount} ratings)',
                      ),
                      Row(
                        children: List.generate(
                          5,
                          (index) => IconButton(
                            onPressed: () =>
                                setState(() => _rating = index + 1),
                            icon: Icon(
                              index < _rating ? Icons.star : Icons.star_border,
                              color: Colors.amber,
                            ),
                          ),
                        ),
                      ),
                      TextField(
                        controller: _commentController,
                        minLines: 2,
                        maxLines: 4,
                        decoration: const InputDecoration(
                          labelText: 'Write a comment',
                          alignLabelWithHint: true,
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (_errorMessage != null)
                        Text(
                          _errorMessage!,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      FilledButton(
                        onPressed: _isSaving ? null : _submit,
                        child: _isSaving
                            ? const CircularProgressIndicator()
                            : const Text('Publish feedback'),
                      ),
                    ] else if (_errorMessage != null) ...[
                      Text(
                        _errorMessage!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ],
                    const Divider(height: 28),
                    if (_comments.isEmpty)
                      const Text('No comments yet.')
                    else
                      ..._comments
                          .where((comment) => comment.parentId == null)
                          .expand(_buildCommentWidgets),
                  ],
                ),
              ),
      ),
    );
  }
}
