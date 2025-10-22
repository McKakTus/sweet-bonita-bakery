import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../helpers/image_paths.dart';
import '../models/recipe.dart';
import '../providers/player_progress_provider.dart';
import '../widgets/primary_button.dart';
import '../widgets/stroke_text.dart';

class RecipeScreen extends ConsumerWidget {
  const RecipeScreen({super.key, required this.recipe});

  final Recipe recipe;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progressAsync = ref.watch(playerProgressProvider);
    final progress = progressAsync.value;
    final bool alreadyCooked = progress?.cookedRecipeIds.contains(recipe.id) ?? false;
    final _RewardPlan rewardPlan = _rewardFor(recipe);

    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          recipe.imageAsset.isNotEmpty ? recipe.imageAsset : Images.background,
          fit: BoxFit.cover,
        ),
        BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
          child: Container(
            color: Colors.black.withValues(alpha: 0.5),
          ),
        ),
        Scaffold(
          backgroundColor: Colors.transparent,
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(false),
                    icon: const Icon(Icons.close_rounded, color: Colors.white),
                  ),
                  const SizedBox(height: 12),
                  StrokeText(
                    text: recipe.name,
                    fontSize: 42,
                    strokeColor: const Color(0x66000000),
                    fillColor: Colors.white,
                    shadowColor: Colors.black45,
                    shadowBlurRadius: 6,
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      _InfoChip(label: recipe.category.toUpperCase()),
                      const SizedBox(width: 8),
                      _InfoChip(label: recipe.difficultyLabel),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    recipe.description,
                    style: const TextStyle(color: Colors.white70, fontSize: 16, height: 1.4),
                  ),
                  const SizedBox(height: 24),
                  _SectionTitle(title: 'Ingredients'),
                  const SizedBox(height: 8),
                  ...recipe.ingredients.map(
                    (ingredient) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('• ', style: TextStyle(color: Colors.white70, fontSize: 16)),
                          Expanded(
                            child: Text(
                              ingredient,
                              style: const TextStyle(color: Colors.white, fontSize: 16),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  _SectionTitle(title: 'Steps'),
                  const SizedBox(height: 8),
                  ...recipe.steps.asMap().entries.map(
                    (entry) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${entry.key + 1}. ',
                            style: const TextStyle(color: Colors.orangeAccent, fontSize: 16),
                          ),
                          Expanded(
                            child: Text(
                              entry.value,
                              style: const TextStyle(color: Colors.white, fontSize: 16, height: 1.4),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  _SectionTitle(title: 'Cooking Reward'),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      if (rewardPlan.coins > 0)
                        _RewardPill(
                          icon: Images.coin,
                          label: '+${rewardPlan.coins} coins',
                        ),
                      if (rewardPlan.coins > 0 && rewardPlan.xp > 0)
                        const SizedBox(width: 8),
                      if (rewardPlan.xp > 0)
                        _RewardPill(
                          icon: Images.xp,
                          label: '+${rewardPlan.xp} XP',
                        ),
                      if (rewardPlan.coins <= 0 && rewardPlan.xp <= 0)
                        const Text(
                          'No reward here—just the joy of baking!',
                          style: TextStyle(color: Colors.white70),
                        ),
                    ],
                  ),
                  const SizedBox(height: 32),
                  PrimaryButton(
                    label: alreadyCooked ? 'Recipe already cooked' : 'Mark as cooked',
                    enabled: !alreadyCooked,
                    onPressed: alreadyCooked
                        ? null
                        : () async {
                            final notifier = ref.read(playerProgressProvider.notifier);
                            await notifier.markRecipeCooked(recipe.id);
                            if (rewardPlan.coins > 0) {
                              await notifier.addChips(rewardPlan.coins);
                            }
                            if (rewardPlan.xp > 0) {
                              await notifier.addXp(rewardPlan.xp);
                            }
                            if (!context.mounted) return;
                            await _showCelebrationPopup(context, recipe, rewardPlan);
                            if (!context.mounted) return;
                            Navigator.of(context).pop(true);
                          },
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

_RewardPlan _rewardFor(Recipe recipe) {
  const Map<RecipeDifficulty, int> baseCoins = {
    RecipeDifficulty.easy: 30,
    RecipeDifficulty.medium: 45,
    RecipeDifficulty.hard: 60,
    RecipeDifficulty.expert: 80,
  };
  const Map<RecipeDifficulty, int> baseXp = {
    RecipeDifficulty.easy: 12,
    RecipeDifficulty.medium: 18,
    RecipeDifficulty.hard: 26,
    RecipeDifficulty.expert: 34,
  };

  final coins = baseCoins[recipe.difficulty] ?? 40;
  final xp = baseXp[recipe.difficulty] ?? 18;
  return _RewardPlan(coins: coins, xp: xp);
}

class _RewardPlan {
  const _RewardPlan({required this.coins, required this.xp});

  final int coins;
  final int xp;
}

Future<void> _showCelebrationPopup(
  BuildContext context,
  Recipe recipe,
  _RewardPlan rewardPlan,
) async {
  await showGeneralDialog<void>(
    context: context,
    barrierLabel: 'celebration',
    barrierDismissible: false,
    barrierColor: Colors.black.withValues(alpha: 0.55),
    transitionDuration: const Duration(milliseconds: 260),
    pageBuilder: (_, __, ___) => _CelebrationDialog(
      recipeName: recipe.name,
      rewardPlan: rewardPlan,
    ),
    transitionBuilder: (context, animation, _, child) {
      final curved = Curves.easeOutBack.transform(animation.value);
      return Opacity(
        opacity: animation.value,
        child: Transform.scale(scale: curved, child: child),
      );
    },
  );
}

class _CelebrationDialog extends StatefulWidget {
  const _CelebrationDialog({required this.recipeName, required this.rewardPlan});

  final String recipeName;
  final _RewardPlan rewardPlan;

  @override
  State<_CelebrationDialog> createState() => _CelebrationDialogState();
}

class _CelebrationDialogState extends State<_CelebrationDialog> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Future.delayed(const Duration(milliseconds: 3000), () {
        if (mounted) Navigator.of(context).pop();
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      type: MaterialType.transparency,
      child: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 320),
          margin: const EdgeInsets.symmetric(horizontal: 28),
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 26),
          decoration: BoxDecoration(
            color: const Color(0xFF321A4A),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: const Color(0x44FFFFFF), width: 1.5),
            boxShadow: const [
              BoxShadow(color: Color(0x66000000), blurRadius: 24, offset: Offset(0, 14)),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.celebration_rounded, color: Color(0xFFFFD166), size: 48),
              const SizedBox(height: 14),
              Text(
                'Cooked ${widget.recipeName}!'.toUpperCase(),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  decoration: TextDecoration.none,
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (widget.rewardPlan.coins > 0)
                    _RewardChip(
                      icon: Images.coin,
                      label: '+${widget.rewardPlan.coins}',
                    ),
                  if (widget.rewardPlan.coins > 0 && widget.rewardPlan.xp > 0)
                    const SizedBox(width: 12),
                  if (widget.rewardPlan.xp > 0)
                    _RewardChip(
                      icon: Images.xp,
                      label: '+${widget.rewardPlan.xp} XP',
                    ),
                ],
              ),
              const SizedBox(height: 14),
              const Text(
                'Keep the ovens warm for the next challenge!',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 14,
                  decoration: TextDecoration.none,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RewardChip extends StatelessWidget {
  const _RewardChip({required this.icon, required this.label});

  final String icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0x33FFFFFF),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: const Color(0x44FFFFFF)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image(image: AssetImage(icon), width: 18, height: 18),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(color: Colors.white, fontSize: 14),
          ),
        ],
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white24,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white38),
      ),
      child: Text(
        label,
        style: const TextStyle(color: Colors.white, fontSize: 13, letterSpacing: 0.4),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: const TextStyle(
        color: Colors.white,
        fontSize: 20,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}

class _RewardPill extends StatelessWidget {
  const _RewardPill({required this.icon, required this.label});

  final String icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0x33FFFFFF),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: const Color(0x55FFFFFF)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image(image: AssetImage(icon), width: 18, height: 18),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(color: Colors.white, fontSize: 14),
          ),
        ],
      ),
    );
  }
}
