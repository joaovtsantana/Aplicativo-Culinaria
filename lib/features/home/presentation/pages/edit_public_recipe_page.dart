import 'package:flutter/material.dart';

import '../../../../models/app_user.dart';
import '../../../../models/public_recipe.dart';
import 'edit_user_recipe_page.dart';

/// Compatibility route that delegates to the shared recipe editor.
class EditPublicRecipePage extends StatelessWidget {
  const EditPublicRecipePage({
    required this.recipe,
    required this.user,
    super.key,
  });

  final PublicRecipe recipe;
  final AppUser user;

  @override
  Widget build(BuildContext context) {
    return EditUserRecipePage(publicRecipe: recipe, user: user);
  }
}
