import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'recipe.dart';

class UserRecipe {
  const UserRecipe({
    required this.id,
    required this.name,
    required this.category,
    required this.description,
    required this.ingredients,
    required this.steps,
    required this.imageAsset,
  })  : assert(id != ''),
        assert(name != ''),
        assert(imageAsset != '');

  final String id;
  final String name;
  final String category;
  final String description;
  final List<String> ingredients;
  final List<String> steps;
  final String imageAsset;

  UserRecipe copyWith({
    String? id,
    String? name,
    String? category,
    String? description,
    List<String>? ingredients,
    List<String>? steps,
    String? imageAsset,
  }) {
    return UserRecipe(
      id: id ?? this.id,
      name: name ?? this.name,
      category: category ?? this.category,
      description: description ?? this.description,
      ingredients: ingredients ?? this.ingredients,
      steps: steps ?? this.steps,
      imageAsset: imageAsset ?? this.imageAsset,
    );
  }

  Recipe toRecipe() {
    return Recipe(
      id: id,
      name: name,
      category: category,
      description: description,
      ingredients: ingredients,
      steps: steps,
      imageAsset: imageAsset,
      rewardCoins: 0,
      rewardXp: 0,
      price: 0,
      difficulty: RecipeDifficulty.easy,
      unlockedByDefault: true,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'name': name,
      'category': category,
      'description': description,
      'ingredients': ingredients,
      'steps': steps,
      'image': imageAsset,
    };
  }

  static UserRecipe fromJson(Map<String, dynamic> json) {
    List<String> parseList(dynamic value) {
      if (value is List) {
        return value
            .map((item) => (item as String?)?.trim())
            .whereType<String>()
            .where((item) => item.isNotEmpty)
            .toList(growable: false);
      }
      if (value is String && value.trim().isNotEmpty) {
        return LineSplitter.split(value)
            .map((item) => item.trim())
            .where((item) => item.isNotEmpty)
            .toList(growable: false);
      }
      return const <String>[];
    }

    final id = (json['id'] as String?)?.trim() ?? '';
    final name = (json['name'] as String?)?.trim() ?? '';
    final category = (json['category'] as String?)?.trim() ?? 'general';
    final description = (json['description'] as String?)?.trim() ?? '';
    final image = (json['image'] as String?)?.trim() ?? '';

    return UserRecipe(
      id: id,
      name: name,
      category: category,
      description: description,
      ingredients: parseList(json['ingredients']),
      steps: parseList(json['steps']),
      imageAsset: image,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is UserRecipe &&
        other.id == id &&
        other.name == name &&
        other.category == category &&
        other.description == description &&
        listEquals(other.ingredients, ingredients) &&
        listEquals(other.steps, steps) &&
        other.imageAsset == imageAsset;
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
      );
}
