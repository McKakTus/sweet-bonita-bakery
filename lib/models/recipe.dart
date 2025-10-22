import 'dart:convert';

import 'package:flutter/foundation.dart';

enum RecipeDifficulty { easy, medium, hard, expert }

/// Core domain entity describing a single bakery recipe that can be
/// unlocked, viewed and cooked by the player.
class Recipe {
  Recipe({
    required String id,
    required String name,
    required String category,
    required String description,
    required List<String> ingredients,
    required List<String> steps,
    required String imageAsset,
    int? rewardCoins,
    int? rewardXp,
    int? price,
    RecipeDifficulty? difficulty,
    bool? unlockedByDefault,
  })  : assert(id.trim().isNotEmpty, 'Recipe id cannot be empty'),
        assert(name.trim().isNotEmpty, 'Recipe name cannot be empty'),
        assert(imageAsset.trim().isNotEmpty, 'Recipe image asset cannot be empty'),
        id = id.trim(),
        name = name.trim(),
        category = category.trim(),
        description = description.trim(),
        ingredients = List<String>.unmodifiable(
          ingredients.map((item) => item.trim()).where((item) => item.isNotEmpty),
        ),
        steps = List<String>.unmodifiable(
          steps.map((step) => step.trim()).where((step) => step.isNotEmpty),
        ),
        imageAsset = imageAsset.trim(),
        rewardCoins = (rewardCoins ?? 0).clamp(0, 1 << 31),
        rewardXp = (rewardXp ?? 0).clamp(0, 1 << 31),
        price = (price ?? 0).clamp(0, 1 << 31),
        difficulty = difficulty ?? RecipeDifficulty.easy,
        unlockedByDefault = unlockedByDefault ?? false;

  /// Unique identifier persisted in storage.
  final String id;

  /// Display name presented to the player.
  final String name;

  /// Optional grouping for wheel segments, stats, filtering.
  final String category;

  /// Short description or story for the recipe.
  final String description;

  /// Required ingredients list.
  final List<String> ingredients;

  /// Preparation steps in order.
  final List<String> steps;

  /// Asset path for the hero image shown with the recipe.
  final String imageAsset;

  /// Rewarded coins after cooking the recipe.
  final int rewardCoins;

  /// Rewarded XP after cooking the recipe.
  final int rewardXp;

  /// Purchase cost inside the bakery shop if locked.
  final int price;

  final RecipeDifficulty difficulty;
  final bool unlockedByDefault;

  String get difficultyLabel => switch (difficulty) {
        RecipeDifficulty.easy => 'Easy',
        RecipeDifficulty.medium => 'Medium',
        RecipeDifficulty.hard => 'Hard',
        RecipeDifficulty.expert => 'Expert',
      };

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'name': name,
      'category': category,
      'description': description,
      'ingredients': ingredients,
      'steps': steps,
      'image': imageAsset,
      'rewardCoins': rewardCoins,
      'rewardXp': rewardXp,
      'price': price,
      'difficulty': difficulty.name,
      'unlockedByDefault': unlockedByDefault,
    };
  }

  factory Recipe.fromJson(Map<String, dynamic> json, {required int index}) {
    final id = (json['id'] as String?)?.trim();
    final title = (json['name'] as String?)?.trim();
    final image = (json['image'] as String?)?.trim();
    if (id == null || id.isEmpty) {
      throw ArgumentError('Recipe at index $index is missing an id');
    }
    if (title == null || title.isEmpty) {
      throw ArgumentError('Recipe "$id" is missing a name');
    }
    if (image == null || image.isEmpty) {
      throw ArgumentError('Recipe "$id" is missing an image asset');
    }

    final difficultyValue = (json['difficulty'] as String?)?.trim().toLowerCase();
    final difficulty = RecipeDifficulty.values.firstWhere(
      (value) => value.name == difficultyValue,
      orElse: () => RecipeDifficulty.easy,
    );

    final ingredients = _readStringList(json['ingredients']);
    final steps = _readStringList(json['steps']);

    return Recipe(
      id: id,
      name: title,
      category: (json['category'] as String?)?.trim() ?? 'General',
      description: (json['description'] as String?)?.trim() ?? '',
      ingredients: ingredients,
      steps: steps,
      imageAsset: image,
      rewardCoins: _safeInt(json['rewardCoins']),
      rewardXp: _safeInt(json['rewardXp']),
      price: _safeInt(json['price']),
      difficulty: difficulty,
      unlockedByDefault: json['unlockedByDefault'] == true,
    );
  }

  Recipe copyWith({
    String? id,
    String? name,
    String? category,
    String? description,
    List<String>? ingredients,
    List<String>? steps,
    String? imageAsset,
    int? rewardCoins,
    int? rewardXp,
    int? price,
    RecipeDifficulty? difficulty,
    bool? unlockedByDefault,
  }) {
    return Recipe(
      id: id ?? this.id,
      name: name ?? this.name,
      category: category ?? this.category,
      description: description ?? this.description,
      ingredients: ingredients ?? this.ingredients,
      steps: steps ?? this.steps,
      imageAsset: imageAsset ?? this.imageAsset,
      rewardCoins: rewardCoins ?? this.rewardCoins,
      rewardXp: rewardXp ?? this.rewardXp,
      price: price ?? this.price,
      difficulty: difficulty ?? this.difficulty,
      unlockedByDefault: unlockedByDefault ?? this.unlockedByDefault,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Recipe &&
        other.id == id &&
        other.name == name &&
        other.category == category &&
        other.description == description &&
        listEquals(other.ingredients, ingredients) &&
        listEquals(other.steps, steps) &&
        other.imageAsset == imageAsset &&
        other.rewardCoins == rewardCoins &&
        other.rewardXp == rewardXp &&
        other.price == price &&
        other.difficulty == difficulty &&
        other.unlockedByDefault == unlockedByDefault;
  }

  @override
  int get hashCode => Object.hash(
        id,
        name,
        category,
        description,
        Object.hashAll(ingredients),
        Object.hashAll(steps),
        imageAsset,
        rewardCoins,
        rewardXp,
        price,
        difficulty,
        unlockedByDefault,
      );
}

List<String> _readStringList(dynamic value) {
  if (value is List) {
    return List<String>.unmodifiable(
      value
          .whereType<String>()
          .map((str) => str.trim())
          .where((str) => str.isNotEmpty),
    );
  }
  return const <String>[];
}

int _safeInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) {
    final parsed = int.tryParse(value);
    if (parsed != null) return parsed;
  }
  return 0;
}

/// Utility used for serialising lists of recipes to a JSON string for storage.
String encodeRecipes(List<Recipe> recipes) =>
    jsonEncode(recipes.map((recipe) => recipe.toJson()).toList(growable: false));

