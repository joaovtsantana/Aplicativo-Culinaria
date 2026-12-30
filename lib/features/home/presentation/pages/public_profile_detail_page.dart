import 'package:flutter/material.dart';

import '../../../../models/public_profile.dart';
import '../../../../models/public_recipe.dart';

class PublicProfileDetailPage extends StatelessWidget {
  const PublicProfileDetailPage({
    required this.profile,
    required this.recipes,
    super.key,
  });

  final PublicProfile profile;
  final List<PublicRecipe> recipes;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('User profile')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const CircleAvatar(
            radius: 44,
            child: Icon(Icons.person_outline, size: 44),
          ),
          const SizedBox(height: 16),
          Text(
            '@${profile.username}',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 4),
          Text(
            profile.displayName,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          const SizedBox(height: 20),
          Card(
            child: ListTile(
              leading: const Icon(Icons.restaurant_menu),
              title: const Text('Community recipes'),
              subtitle: Text(
                '${recipes.length} ${recipes.length == 1 ? 'recipe' : 'recipes'} published',
              ),
              trailing: CircleAvatar(child: Text('${recipes.length}')),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Published recipes',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          if (recipes.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: Text('This user has no public recipes yet.'),
              ),
            )
          else
            ...recipes.map(
              (recipe) => Card(
                child: ExpansionTile(
                  leading: const Icon(Icons.restaurant_menu),
                  title: Text(recipe.title),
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
                      child: Text(recipe.ingredients),
                    ),
                    const SizedBox(height: 12),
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
              ),
            ),
        ],
      ),
    );
  }
}
