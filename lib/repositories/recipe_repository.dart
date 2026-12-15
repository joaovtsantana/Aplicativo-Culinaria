import '../models/recipe.dart';
import '../services/spoonacular_service.dart';

abstract interface class RecipeRepository {
  Future<List<Recipe>> search(String query);
}

class SpoonacularRecipeRepository implements RecipeRepository {
  const SpoonacularRecipeRepository({required this.service});

  final SpoonacularService service;

  @override
  Future<List<Recipe>> search(String query) => service.searchRecipes(query);
}
