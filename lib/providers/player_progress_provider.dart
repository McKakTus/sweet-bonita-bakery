import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/player_progress.dart';
import 'storage_providers.dart';

const int _kStartingChips = 0;
const int _kDefaultBet = 0;

class LevelUpEvent {
  LevelUpEvent(this.level, this.label);

  final PlayerLevel level;
  final String label;
}

final levelUpEventProvider = StateProvider<LevelUpEvent?>((ref) => null);

class PlayerProgressNotifier extends AsyncNotifier<PlayerProgress> {
  late String _profileId;

  String _xpKey() => composeProfileKey(xpKeyBase, _profileId);
  String _chipsKey() => composeProfileKey(chipsKeyBase, _profileId);
  String _legacyCoinsKey() => composeProfileKey(coinsKeyBase, _profileId);
  String _usedWordsKey() => composeProfileKey(usedWordsKeyBase, _profileId);
  String _legacyUsedQuestionsKey() =>
      composeProfileKey(usedQuestionsKeyBase, _profileId);
  String _betKey() => composeProfileKey(currentBetKeyBase, _profileId);
  String _streakKey() => composeProfileKey(streakKeyBase, _profileId);
  String _ownedRecipesKey() => composeProfileKey(ownedRecipesKeyBase, _profileId);
  String _cookedRecipesKey() => composeProfileKey(cookedRecipesKeyBase, _profileId);

  @override
  Future<PlayerProgress> build() async {
    final prefs = await ref.watch(sharedPreferencesProvider.future);
    final active = readActiveProfile(prefs);
    _profileId = active?.id ?? 'default';

    final xp = prefs.getInt(_xpKey()) ?? 0;

    final chips = prefs.getInt(_chipsKey()) ??
        prefs.getInt(_legacyCoinsKey()) ??
        _kStartingChips;
    if (!prefs.containsKey(_chipsKey())) {
      await prefs.setInt(_chipsKey(), chips);
    }

    final used = prefs.getStringList(_usedWordsKey()) ??
        prefs.getStringList(_legacyUsedQuestionsKey()) ??
        <String>[];

    final currentBet = prefs.getInt(_betKey()) ?? _kDefaultBet;
    final streak = prefs.getInt(_streakKey()) ?? 0;
    final ownedRecipes = prefs.getStringList(_ownedRecipesKey()) ?? <String>[];
    final cookedRecipes = prefs.getStringList(_cookedRecipesKey()) ?? used;

    return PlayerProgress(
      xp: xp,
      chips: chips,
      completedWordIds: used.toSet(),
      currentBet: currentBet,
      streak: streak,
      ownedRecipeIds: ownedRecipes.toSet(),
      cookedRecipeIds: cookedRecipes.toSet(),
    );
  }

  Future<void> addXp(int amount) async {
    if (amount == 0) return;
    final current = await _ensureValue();
    final previousLevel = current.level;
    final updated = current.copyWith(
      xp: (current.xp + amount).clamp(0, 1 << 31).toInt(),
    );
    await _persist(updated);
    _maybeEmitLevelUp(previousLevel, updated.level);
    state = AsyncData(updated);
  }

  Future<void> addChips(int amount) async {
    if (amount == 0) return;
    final current = await _ensureValue();
    final updated = current.copyWith(
      chips: (current.chips + amount).clamp(0, 1 << 31).toInt(),
    );
    await _persist(updated);
    state = AsyncData(updated);
  }

  Future<void> addCoins(int amount) => addChips(amount);

  Future<void> spendChips(int amount) async {
    if (amount <= 0) return;
    final current = await _ensureValue();
    final remaining = (current.chips - amount).clamp(0, 1 << 31).toInt();
    final updated = current.copyWith(chips: remaining);
    await _persist(updated);
    state = AsyncData(updated);
  }

  Future<void> setCurrentBet(int amount) async {
    final current = await _ensureValue();
    final updated = current.copyWith(currentBet: amount);
    await _persist(updated);
    state = AsyncData(updated);
  }

  Future<void> incrementStreak() async {
    final current = await _ensureValue();
    final updated = current.copyWith(streak: current.streak + 1);
    await _persist(updated);
    state = AsyncData(updated);
  }

  Future<void> resetStreak() async {
    final current = await _ensureValue();
    if (current.streak == 0) return;
    final updated = current.copyWith(streak: 0);
    await _persist(updated);
    state = AsyncData(updated);
  }

  Future<void> markQuestionUsed(String questionId) async {
    await markWordCompleted(questionId);
  }

  Future<void> markWordCompleted(String wordId) async {
    final current = await _ensureValue();
    if (current.completedWordIds.contains(wordId)) {
      return;
    }
    final updatedUsed = Set<String>.from(current.completedWordIds)..add(wordId);
    final updatedCooked = Set<String>.from(current.cookedRecipeIds)..add(wordId);
    final updated = current.copyWith(
      completedWordIds: updatedUsed,
      cookedRecipeIds: updatedCooked,
    );
    await _persist(updated);
    state = AsyncData(updated);
  }

  Future<void> unlockRecipe(String recipeId) async {
    final current = await _ensureValue();
    if (current.ownedRecipeIds.contains(recipeId)) {
      return;
    }
    final updatedOwned = Set<String>.from(current.ownedRecipeIds)..add(recipeId);
    final updated = current.copyWith(ownedRecipeIds: updatedOwned);
    await _persist(updated);
    state = AsyncData(updated);
  }

  Future<bool> purchaseRecipe({required String recipeId, required int price}) async {
    final current = await _ensureValue();
    final int cost = price.clamp(0, 1 << 31).toInt();
    if (current.ownedRecipeIds.contains(recipeId)) {
      return true;
    }
    if (cost > current.chips) {
      return false;
    }
    final updatedOwned = Set<String>.from(current.ownedRecipeIds)..add(recipeId);
    final updated = current.copyWith(
      chips: current.chips - cost,
      ownedRecipeIds: updatedOwned,
    );
    await _persist(updated);
    state = AsyncData(updated);
    return true;
  }

  Future<void> markRecipeCooked(String recipeId) async {
    final current = await _ensureValue();
    if (current.cookedRecipeIds.contains(recipeId)) {
      return;
    }
    final updatedCooked = Set<String>.from(current.cookedRecipeIds)..add(recipeId);
    final updated = current.copyWith(cookedRecipeIds: updatedCooked);
    await _persist(updated);
    state = AsyncData(updated);
  }

  Future<void> resetProgress() async {
    final reset = PlayerProgress(
      xp: 0,
      chips: _kStartingChips,
      completedWordIds: <String>{},
      currentBet: _kDefaultBet,
      streak: 0,
      ownedRecipeIds: <String>{},
      cookedRecipeIds: <String>{},
    );
    await _persist(reset);
    state = AsyncData(reset);
  }

  Future<PlayerProgress> _ensureValue() async {
    final current = state.valueOrNull;
    if (current != null) {
      return current;
    }
    final prefs = await ref.read(sharedPreferencesProvider.future);
    final xp = prefs.getInt(_xpKey()) ?? 0;
    final chips = prefs.getInt(_chipsKey()) ??
        prefs.getInt(_legacyCoinsKey()) ??
        _kStartingChips;
    final used = prefs.getStringList(_usedWordsKey()) ??
        prefs.getStringList(_legacyUsedQuestionsKey()) ??
        <String>[];
    final currentBet = prefs.getInt(_betKey()) ?? _kDefaultBet;
    final streak = prefs.getInt(_streakKey()) ?? 0;
    final ownedRecipes = prefs.getStringList(_ownedRecipesKey()) ?? <String>[];
    final cookedRecipes = prefs.getStringList(_cookedRecipesKey()) ?? used;
    final progress = PlayerProgress(
      xp: xp,
      chips: chips,
      completedWordIds: used.toSet(),
      currentBet: currentBet,
      streak: streak,
      ownedRecipeIds: ownedRecipes.toSet(),
      cookedRecipeIds: cookedRecipes.toSet(),
    );
    state = AsyncData(progress);
    return progress;
  }

  Future<void> _persist(PlayerProgress progress) async {
    final prefs = await ref.read(sharedPreferencesProvider.future);
    await prefs.setInt(_xpKey(), progress.xp);
    await prefs.setInt(_chipsKey(), progress.chips);
    await prefs.setInt(_betKey(), progress.currentBet);
    await prefs.setInt(_streakKey(), progress.streak);
    await prefs.setStringList(
      _usedWordsKey(),
      progress.completedWordIds.toList(),
    );
    await prefs.setStringList(
      _ownedRecipesKey(),
      progress.ownedRecipeIds.toList(),
    );
    await prefs.setStringList(
      _cookedRecipesKey(),
      progress.cookedRecipeIds.toList(),
    );
    await prefs.remove(_legacyUsedQuestionsKey());
    await prefs.remove(_legacyCoinsKey());
    await prefs.remove(composeProfileKey(jackpotKeyBase, _profileId));
    await prefs.remove(composeProfileKey(boostsKeyBase, _profileId));
  }

  void _maybeEmitLevelUp(PlayerLevel previous, PlayerLevel current) {
    if (current.index <= previous.index) {
      return;
    }
    ref.read(levelUpEventProvider.notifier).state =
        LevelUpEvent(current, _levelLabel(current));
  }

  String _levelLabel(PlayerLevel level) {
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
}

final playerProgressProvider =
    AsyncNotifierProvider<PlayerProgressNotifier, PlayerProgress>(
      PlayerProgressNotifier.new,
    );
