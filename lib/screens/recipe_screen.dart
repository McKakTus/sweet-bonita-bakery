import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../helpers/image_paths.dart';
import '../models/recipe.dart';
import '../providers/player_progress_provider.dart';
import '../widgets/primary_button.dart';
import '../widgets/stroke_text.dart';
import '../widgets/outlined_text.dart';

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
        ImageFiltered(
          imageFilter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Image.asset(Images.backgroundC, fit: BoxFit.cover),
        ),

        Scaffold(
          backgroundColor: Colors.transparent,
          body: SafeArea(
            bottom: false,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 38),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      InkWell(
                        onTap: () => Navigator.of(context).pop(),
                        child: Ink.image(
                          image: Image.asset(Images.btnAction).image,
                          width: 48,
                          height: 48,
                          fit: BoxFit.fill,
                          child: const Center(
                            child: Icon(
                              Icons.keyboard_arrow_left,
                              color: Colors.white,
                              size: 32,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: StrokeText(
                          text: recipe.name,
                          fontSize: 32,
                        ),
                      )
                    ],
                  ),
                  const SizedBox(height: 18),
                  _InfoChip(label: recipe.category),
                  const SizedBox(height: 16),
                  OutlinedText(
                    text: recipe.description,
                    fontSize: 20,
                    height: 1.4,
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
                          const OutlinedText(
                            text: '• ', 
                            fontSize: 18,
                          ),
                          Expanded(
                            child: OutlinedText(
                              text: ingredient,
                              fontSize: 18,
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
                          OutlinedText(
                            text: '${entry.key + 1}. ',
                            fontSize: 18,
                          ),
                          Expanded(
                            child: OutlinedText(
                              text: entry.value,
                              fontSize: 18,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),
                  PrimaryButton(
                    label: alreadyCooked ? 'Recipe already cooked' : 'Mark as cooked',
                    fontSize: 24,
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
          padding: const EdgeInsets.fromLTRB(30, 32, 30, 30),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(46),
            gradient: const LinearGradient(
              colors: [
                Color(0xFFFFF4FC),
                Color(0xFFE8E6FF),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            border: Border.all(
              color: const Color(0xFFFF8FCA).withValues(alpha: 0.45),
              width: 1.6,
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x26000000),
                blurRadius: 28,
                offset: Offset(0, 20),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              StrokeText(
                text: 'Cooked - ${widget.recipeName}!',
                textAlign: TextAlign.center,
                height: 1.3,
                fontSize: 24,
              ),
              const SizedBox(height: 12),
              const Text(
                'Another creation for your bakery window!',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Color(0xFF746794),
                  fontSize: 15,
                  height: 1.4,
                  decoration: TextDecoration.none,
                ),
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (widget.rewardPlan.coins > 0)
                    _RewardChip(
                      icon: Images.coin,
                      label: '+${widget.rewardPlan.coins} Coins',
                    ),
                  const SizedBox(width: 12),
                  if (widget.rewardPlan.xp > 0)
                    _RewardChip(
                      icon: Images.xp,
                      label: '+${widget.rewardPlan.xp} XP',
                    ),
                ],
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
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        color: Colors.white,
        border: Border.all(
          color: const Color(0xFFFF8FCA).withValues(alpha: 0.5),
          width: 1.4,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1A000000),
            blurRadius: 12,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset(icon, width: 20, height: 20),
          const SizedBox(width: 8),
          Text(
            label,
            style: const TextStyle(
              color: Color(0xFF673F6E),
              fontSize: 16,
              fontWeight: FontWeight.w700,
              decoration: TextDecoration.none,
            ),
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
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white24,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: const Color(0xFFFF699E).withOpacity(0.66), width: 1.8),
      ),
      child: OutlinedText(
        text: label,
        fillColor: Color(0xFFFFFFFF),
        strokeColor: Color(0xFFFF699E),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return OutlinedText(
      text: title,
      fontSize: 24,
      fillColor: Color(0xFFFF699E),
      strokeColor: Color(0xFFFFFFFF),
    );
  }
}
