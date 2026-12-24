import 'package:flutter/material.dart';

import '../../../../models/recipe.dart';
import '../../../../services/spoonacular_service.dart';

class RecipeDetailPage extends StatefulWidget {
  const RecipeDetailPage({required this.recipe, super.key});

  final Recipe recipe;

  @override
  State<RecipeDetailPage> createState() => _RecipeDetailPageState();
}

class _RecipeDetailPageState extends State<RecipeDetailPage> {
  final _service = SpoonacularService();
  late Recipe _recipe;
  var _isLoadingDetails = false;
  String? _detailsError;

  @override
  void initState() {
    super.initState();
    _recipe = widget.recipe;
    if (_recipe.ingredients.isEmpty || _recipe.instructions.isEmpty) {
      _loadCompleteDetails();
    }
  }

  Future<void> _loadCompleteDetails() async {
    setState(() {
      _isLoadingDetails = true;
      _detailsError = null;
    });
    try {
      final details = await _service.getRecipeDetails(_recipe.id);
      if (!mounted) return;
      setState(() => _recipe = details);
    } on SpoonacularException catch (error) {
      if (mounted) setState(() => _detailsError = error.message);
    } finally {
      if (mounted) setState(() => _isLoadingDetails = false);
    }
  }

  String _highResolutionImageUrl(String imageUrl) {
    final resizedUrl = imageUrl.replaceFirst(
      RegExp(r'-\d+x\d+(?=\.[a-zA-Z]+(?:\?|$))'),
      '-636x393',
    );
    if (resizedUrl != imageUrl) return resizedUrl;
    return 'https://img.spoonacular.com/recipes/${_recipe.id}-636x393.jpg';
  }

  Widget _buildRecipeImage() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: _recipe.imageUrl.isEmpty
          ? const ColoredBox(
              color: Color(0xFFFFD8B8),
              child: Center(
                child: Icon(
                  Icons.restaurant,
                  size: 72,
                  color: Color(0xFFE86A33),
                ),
              ),
            )
          : Image.network(
              _highResolutionImageUrl(_recipe.imageUrl),
              width: double.infinity,
              height: double.infinity,
              cacheWidth: 1200,
              filterQuality: FilterQuality.high,
              fit: BoxFit.cover,
              loadingBuilder: (context, child, loadingProgress) {
                if (loadingProgress == null) return child;
                return const ColoredBox(
                  color: Color(0xFFFFD8B8),
                  child: Center(child: CircularProgressIndicator()),
                );
              },
              errorBuilder: (_, __, ___) => Image.network(
                _recipe.imageUrl,
                width: double.infinity,
                height: double.infinity,
                cacheWidth: 1200,
                filterQuality: FilterQuality.high,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const ColoredBox(
                  color: Color(0xFFFFD8B8),
                  child: Center(child: Icon(Icons.restaurant, size: 72)),
                ),
              ),
            ),
    );
  }

  Widget _buildRecipeInfo(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(_recipe.title, style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 12),
        if (_recipe.readyInMinutes != null || _recipe.servings != null)
          Wrap(
            spacing: 16,
            runSpacing: 8,
            children: [
              if (_recipe.readyInMinutes != null)
                Chip(
                  avatar: const Icon(Icons.timer_outlined, size: 18),
                  label: Text('${_recipe.readyInMinutes} min'),
                ),
              if (_recipe.servings != null)
                Chip(
                  avatar: const Icon(Icons.people_outline, size: 18),
                  label: Text('${_recipe.servings} servings'),
                ),
            ],
          ),
        if (_recipe.summary.isNotEmpty) ...[
          const SizedBox(height: 20),
          _Section(title: 'About this recipe', child: Text(_recipe.summary)),
        ],
        if (_recipe.ingredients.isNotEmpty) ...[
          const SizedBox(height: 20),
          _Section(
            title: 'Ingredients',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: _recipe.ingredients
                  .map(
                    (ingredient) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('•  '),
                          Expanded(child: Text(ingredient)),
                        ],
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
        ],
        const SizedBox(height: 20),
        _Section(
          title: 'Preparation method',
          child: Text(
            _recipe.instructions.isEmpty
                ? 'Preparation instructions are not available for this recipe.'
                : _recipe.instructions,
          ),
        ),
        if (_detailsError != null) ...[
          const SizedBox(height: 20),
          Text(
            _detailsError!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
          TextButton.icon(
            onPressed: _isLoadingDetails ? null : _loadCompleteDetails,
            icon: const Icon(Icons.refresh),
            label: const Text('Try again'),
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: const Text('Recipe details'),
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= 800;
          final content = isWide
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: constraints.maxWidth * .44,
                      height: 360,
                      child: _buildRecipeImage(),
                    ),
                    const SizedBox(width: 32),
                    Expanded(child: _buildRecipeInfo(context)),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(height: 260, child: _buildRecipeImage()),
                    const SizedBox(height: 24),
                    _buildRecipeInfo(context),
                  ],
                );

          return Stack(
            children: [
              SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1100),
                    child: content,
                  ),
                ),
              ),
              if (_isLoadingDetails)
                const Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: LinearProgressIndicator(),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        child,
      ],
    );
  }
}
