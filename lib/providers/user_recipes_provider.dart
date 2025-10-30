import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/user_recipe.dart';
import 'storage_providers.dart';

final userRecipesControllerProvider =
    AsyncNotifierProvider<UserRecipesController, List<UserRecipe>>(
  UserRecipesController.new,
);

String generateUserRecipeId() =>
    'user_recipe_${DateTime.now().millisecondsSinceEpoch}';

class UserRecipesController extends AsyncNotifier<List<UserRecipe>> {
  String? _profileId;

  @override
  Future<List<UserRecipe>> build() async {
    final profile = await ref.watch(activeProfileProvider.future);
    final prefs = await ref.watch(sharedPreferencesProvider.future);
    if (profile == null) {
      _profileId = null;
      return const <UserRecipe>[];
    }
    _profileId = profile.id;
    return readUserRecipes(prefs, profile.id);
  }

  Future<void> addRecipe(UserRecipe recipe) async {
    final profileId = await _ensureProfileId();
    if (profileId == null) return;
    final prefs = await ref.read(sharedPreferencesProvider.future);
    final current = await _currentRecipes();
    final existingIndex = current.indexWhere((element) => element.id == recipe.id);
    final List<UserRecipe> updated;
    if (existingIndex >= 0) {
      updated = List<UserRecipe>.from(current)
        ..[existingIndex] = recipe;
    } else {
      updated = List<UserRecipe>.from(current)..add(recipe);
    }
    state = AsyncData(updated);
    await writeUserRecipes(prefs, profileId, updated);
  }

  Future<void> updateRecipe(UserRecipe recipe) async {
    await addRecipe(recipe);
  }

  Future<void> deleteRecipe(String recipeId) async {
    final profileId = await _ensureProfileId();
    if (profileId == null) return;
    final prefs = await ref.read(sharedPreferencesProvider.future);
    final current = await _currentRecipes();
    final updated = current.where((recipe) => recipe.id != recipeId).toList();
    state = AsyncData(updated);
    await writeUserRecipes(prefs, profileId, updated);
  }

  Future<List<UserRecipe>> _currentRecipes() async {
    final value = state.value;
    if (value != null) return value;
    return await future;
  }

  Future<String?> _ensureProfileId() async {
    if (_profileId != null) return _profileId;
    final profile = await ref.read(activeProfileProvider.future);
    _profileId = profile?.id;
    return _profileId;
  }
}
