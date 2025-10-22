import 'package:flutter/foundation.dart';

enum PlayerLevel { beginner, learner, intermediate, advanced, pro }

class PlayerProgress {
  const PlayerProgress({
    required this.xp,
    required this.chips,
    required this.completedWordIds,
    required this.currentBet,
    required this.streak,
    required this.ownedRecipeIds,
    required this.cookedRecipeIds,
  });

  final int xp;
  final int chips;
  final Set<String> completedWordIds;
  final int currentBet;
  final int streak;
  final Set<String> ownedRecipeIds;
  final Set<String> cookedRecipeIds;

  /// Backwards-compatibility getter while legacy quiz code is still in place.
  Set<String> get usedQuestionIds => completedWordIds;

  /// Legacy accessor for code still referencing coins.
  @Deprecated('Use chips instead of coins')
  int get coins => chips;

  PlayerLevel get level {
    if (xp >= 500) return PlayerLevel.pro;
    if (xp >= 300) return PlayerLevel.advanced;
    if (xp >= 150) return PlayerLevel.intermediate;
    if (xp >= 50) return PlayerLevel.learner;
    return PlayerLevel.beginner;
  }

  String get levelLabel {
    switch (level) {
      case PlayerLevel.beginner:
        return 'Beginner';
      case PlayerLevel.learner:
        return 'Learner';
      case PlayerLevel.intermediate:
        return 'Intermediate';
      case PlayerLevel.advanced:
        return 'Advanced';
      case PlayerLevel.pro:
        return 'Pro';
    }
  }

  PlayerProgress copyWith({
    int? xp,
    int? chips,
    Set<String>? completedWordIds,
    Set<String>? usedQuestionIds,
    int? currentBet,
    int? streak,
    Set<String>? ownedRecipeIds,
    Set<String>? cookedRecipeIds,
  }) {
    return PlayerProgress(
      xp: xp ?? this.xp,
      chips: chips ?? this.chips,
      completedWordIds:
          completedWordIds ?? usedQuestionIds ?? this.completedWordIds,
      currentBet: currentBet ?? this.currentBet,
      streak: streak ?? this.streak,
      ownedRecipeIds: ownedRecipeIds ?? this.ownedRecipeIds,
      cookedRecipeIds: cookedRecipeIds ?? this.cookedRecipeIds,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is PlayerProgress &&
        other.xp == xp &&
        other.chips == chips &&
        other.currentBet == currentBet &&
        other.streak == streak &&
        setEquals(other.completedWordIds, completedWordIds) &&
        setEquals(other.ownedRecipeIds, ownedRecipeIds) &&
        setEquals(other.cookedRecipeIds, cookedRecipeIds);
  }

  @override
  int get hashCode => Object.hash(
        xp,
        chips,
        currentBet,
        streak,
        Object.hashAll(completedWordIds),
        Object.hashAll(ownedRecipeIds),
        Object.hashAll(cookedRecipeIds),
      );
}
