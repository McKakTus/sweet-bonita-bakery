import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/recipe.dart';
import 'player_progress_provider.dart';

/// Loads the full bakery recipe catalog bundled with the app.
final recipeCatalogProvider = FutureProvider<List<Recipe>>((ref) async {
  final jsonString = await rootBundle.loadString('assets/recipes.json');
  final dynamic decoded = jsonDecode(jsonString);
  if (decoded is! List) {
    throw const FormatException('Expected a list of recipes');
  }

  return decoded
      .asMap()
      .entries
      .map(
        (entry) => Recipe.fromJson(
          entry.value as Map<String, dynamic>,
          index: entry.key,
        ),
      )
      .toList(growable: false);
});

/// Exposes the set of recipes the current player can view immediately.
final unlockedRecipesProvider = Provider<AsyncValue<List<Recipe>>>((ref) {
  final catalog = ref.watch(recipeCatalogProvider);
  final progress = ref.watch(playerProgressProvider);

  return catalog.when(
    data: (recipes) => progress.when(
      data: (progressValue) {
        final unlockedIds = progressValue.ownedRecipeIds;
        final unlocked = recipes
            .where(
              (recipe) =>
                  recipe.unlockedByDefault || unlockedIds.contains(recipe.id),
            )
            .toList(growable: false);
        return AsyncData<List<Recipe>>(unlocked);
      },
      loading: AsyncLoading.new,
      error: AsyncError.new,
    ),
    loading: AsyncLoading.new,
    error: AsyncError.new,
  );
});

/// Recipes still locked for the current player (available for purchase).
final lockedRecipesProvider = Provider<AsyncValue<List<Recipe>>>((ref) {
  final catalog = ref.watch(recipeCatalogProvider);
  final progress = ref.watch(playerProgressProvider);

  return catalog.when(
    data: (recipes) => progress.when(
      data: (progressValue) {
        final unlockedIds = progressValue.ownedRecipeIds;
        final locked = recipes
            .where(
              (recipe) =>
                  !recipe.unlockedByDefault && !unlockedIds.contains(recipe.id),
            )
            .toList(growable: false);
        return AsyncData<List<Recipe>>(locked);
      },
      loading: AsyncLoading.new,
      error: AsyncError.new,
    ),
    loading: AsyncLoading.new,
    error: AsyncError.new,
  );
});
