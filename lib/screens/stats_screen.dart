import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../helpers/image_paths.dart';
import '../models/player_progress.dart';
import '../models/recipe.dart';
import '../providers/player_progress_provider.dart';
import '../providers/recipe_providers.dart';
import '../providers/storage_providers.dart';
import '../widgets/header.dart';
import '../widgets/primary_button.dart';
import '../widgets/stroke_text.dart';
import '../widgets/snackbar.dart';

import 'create_account_screen.dart';
import 'login_screen.dart';

class StatsScreen extends ConsumerStatefulWidget {
  const StatsScreen({super.key});

  static const routeName = '/stats';

  @override
  ConsumerState<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends ConsumerState<StatsScreen> {
  bool _isRedirecting = false;

  @override
  Widget build(BuildContext context) {
    final profileAsync = ref.watch(activeProfileProvider);
    final progressAsync = ref.watch(playerProgressProvider);
    final recipesAsync = ref.watch(recipeCatalogProvider);

    return Stack(
      fit: StackFit.expand,
      children: [
        ImageFiltered(
          imageFilter: ImageFilter.blur(sigmaX: 2, sigmaY: 2),
          child: Image.asset(Images.backgroundC, fit: BoxFit.cover),
        ),

        Scaffold(
          backgroundColor: Colors.transparent,
          body: profileAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, _) => _ErrorState(message: error.toString()),
            data: (profile) {
              if (profile == null) {
                _redirectToAuth();
                return const Center(child: CircularProgressIndicator());
              }
              return progressAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, _) => _ErrorState(message: error.toString()),
                data: (progress) => recipesAsync.when(
                  loading: () => const Center(child: CircularProgressIndicator()),
                  error: (error, _) => _ErrorState(message: error.toString()),
                  data: (recipes) => _DashboardContent(
                    profile: profile,
                    progress: progress,
                    recipes: recipes,
                    onResetPressed: () => _handleReset(context),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Future<void> _handleReset(BuildContext context) async {
    final confirmed = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            backgroundColor: const Color(0xFF141414),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: const Text(
              'Reset progress?',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
            ),
            content: const Text(
              'This clears cooked recipes, XP, and coins. Ready to start fresh?',
              style: TextStyle(color: Colors.white70),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFFFFAF28),
                  foregroundColor: Colors.black,
                ),
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text('Reset'),
              ),
            ],
          ),
        ) ??
        false;

    if (!confirmed || !mounted) return;

    await ref.read(playerProgressProvider.notifier).resetProgress();
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      buildAppSnackBar(
        'Progress reset. Spin the wheel for fresh bakes!',
        icon: Icons.refresh,
        accentColor: const Color(0xFF6DD3FF),
      ),
    );
  }

  void _redirectToAuth() {
    if (_isRedirecting) return;
    _isRedirecting = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final prefs = await ref.read(sharedPreferencesProvider.future);
      final profiles = readAllProfiles(prefs);
      if (!mounted) return;
      final route = profiles.isEmpty
          ? CreateAccountScreen.routeName
          : LoginScreen.routeName;
      Navigator.of(context).pushNamedAndRemoveUntil(route, (route) => false);
    });
  }
}

class _DashboardContent extends StatelessWidget {
  const _DashboardContent({
    required this.profile,
    required this.progress,
    required this.recipes,
    required this.onResetPressed,
  });

  final ProfileData profile;
  final PlayerProgress progress;
  final List<Recipe> recipes;
  final VoidCallback onResetPressed;

  @override
  Widget build(BuildContext context) {
    final defaultOwned = recipes
        .where((recipe) => recipe.unlockedByDefault)
        .map((recipe) => recipe.id)
        .toSet();
    final ownedRecipeIds = <String>{
      ...defaultOwned,
      ...progress.ownedRecipeIds,
    };
    final cookedRecipeIds = progress.cookedRecipeIds;

    final ownedRecipes = recipes
        .where((recipe) => ownedRecipeIds.contains(recipe.id))
        .toList(growable: false);
    final cookedRecipes = recipes
        .where((recipe) => cookedRecipeIds.contains(recipe.id))
        .toList(growable: false);
    final lockedRecipes = recipes
        .where((recipe) => !ownedRecipeIds.contains(recipe.id))
        .toList(growable: false)
      ..sort((a, b) => a.price.compareTo(b.price));

    final categoryStats = _buildCategoryStats(recipes, cookedRecipeIds);
    final highlightCategory = categoryStats.isEmpty
        ? null
        : categoryStats.reduce(
            (a, b) => a.progressRatio >= b.progressRatio ? a : b,
          );

    final topCooked = List<Recipe>.from(cookedRecipes)
      ..sort(
        (a, b) => _difficultyRank(b.difficulty) - _difficultyRank(a.difficulty),
      );

    final showcaseCooked = topCooked.take(3).toList(growable: false);
    final showcaseLocked = lockedRecipes.take(3).toList(growable: false);

    final summaryMetrics = [
      _SummaryMetric(
        label: 'Coins',
        value: progress.chips.toString(),
        icon: Icons.monetization_on_outlined,
        accent: const Color(0xFFFFAF28),
      ),
      _SummaryMetric(
        label: 'Bakery XP',
        value: progress.xp.toString(),
        icon: Icons.auto_awesome,
        accent: const Color(0xFF6DD3FF),
      ),
      _SummaryMetric(
        label: 'Recipes Owned',
        value: '${ownedRecipes.length}/${recipes.length}',
        icon: Icons.menu_book_rounded,
        accent: const Color(0xFF00F5A0),
      ),
      _SummaryMetric(
        label: 'Recipes Cooked',
        value: cookedRecipes.length.toString(),
        icon: Icons.cookie_outlined,
        accent: const Color(0xFFFF7A7A),
      ),
      _SummaryMetric(
        label: 'Spin Streak',
        value: progress.streak.toString(),
        icon: Icons.local_fire_department,
        accent: const Color(0xFFFF8A65),
      ),
    ];

    return Column(
      children: [
        ProfileHeader(
          userName: profile.name,
          avatarIndex: profile.avatarIndex,
          progress: progress,
          onStatsTap: () => Navigator.of(context).pop(),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 32, 24, 48),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const StrokeText(
                  text: 'BAKER DASHBOARD',
                  fontSize: 44,
                  strokeColor: Color(0xFFD8D5EA),
                  fillColor: Colors.white,
                  shadowColor: Color(0xFF46557B),
                  shadowBlurRadius: 2,
                  height: 1.1,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 18),
                const Text(
                  'See how your bakery is growing, which categories you have mastered, and what to cook next.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white60, fontSize: 16),
                ),
                const SizedBox(height: 24),
                if (highlightCategory != null)
                  _HighlightBanner(category: highlightCategory),
                const SizedBox(height: 32),
                if (categoryStats.isNotEmpty) ...[
                  const _SectionTitle(title: 'Category Oven Heat'),
                  const SizedBox(height: 12),
                  _CategoryProgressGrid(stats: categoryStats),
                ],
                const SizedBox(height: 28),
                const _SectionTitle(title: 'Chef Specials'),
                const SizedBox(height: 12),
                if (showcaseCooked.isEmpty)
                  const _EmptyHint(
                    message: 'You haven\'t cooked anything yet. Spin the wheel to fire up your first recipe!',
                  )
                else
                  _RecipeShowcase(
                    recipes: showcaseCooked,
                    ctaLabel: 'Cooked',
                    onRecipeTap: (recipe) => _openRecipe(context, recipe),
                  ),
                const SizedBox(height: 18),
                const _SectionTitle(title: 'Next Unlock Goals'),
                const SizedBox(height: 12),
                if (showcaseLocked.isEmpty)
                  const _EmptyHint(
                    message: 'You own every recipe in the collection. Amazing!',
                  )
                else
                  _RecipeShowcase(
                    recipes: showcaseLocked,
                    ctaLabel: 'Unlock for',
                    showPrice: true,
                  ),
                const SizedBox(height: 18),
                const _SectionTitle(title: 'Bakery Stats Overview'),
                const SizedBox(height: 12),
                _SummaryBoard(metrics: summaryMetrics),
                const SizedBox(height: 32),
                PrimaryButton(
                  label: 'Reset Bakery Progress',
                  onPressed: onResetPressed,
                  backgroundColor: const Color(0xFFE74C3C),
                  borderColor: const Color(0xFFB3392A),
                  textStyle: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    decoration: TextDecoration.none,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  static List<_CategoryStat> _buildCategoryStats(
    List<Recipe> recipes,
    Set<String> cookedIds,
  ) {
    final Map<String, int> totals = <String, int>{};
    final Map<String, int> cooked = <String, int>{};

    for (final recipe in recipes) {
      final category = recipe.category.trim().isEmpty ? 'General' : recipe.category.trim();
      totals.update(category, (value) => value + 1, ifAbsent: () => 1);
      if (cookedIds.contains(recipe.id)) {
        cooked.update(category, (value) => value + 1, ifAbsent: () => 1);
      }
    }

    final stats = totals.entries
        .map((entry) {
          final cookedCount = cooked[entry.key] ?? 0;
          return _CategoryStat(
            category: entry.key,
            total: entry.value,
            cooked: cookedCount,
          );
        })
        .toList(growable: false)
      ..sort((a, b) => b.progressRatio.compareTo(a.progressRatio));

    return stats;
  }

  static int _difficultyRank(RecipeDifficulty difficulty) {
    switch (difficulty) {
      case RecipeDifficulty.easy:
        return 1;
      case RecipeDifficulty.medium:
        return 2;
      case RecipeDifficulty.hard:
        return 3;
      case RecipeDifficulty.expert:
        return 4;
    }
  }

  Future<void> _openRecipe(BuildContext context, Recipe recipe) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.55),
      builder: (context) {
        return _RecipePreviewSheet(recipe: recipe);
      },
    );
  }
}

class _RecipePreviewSheet extends StatelessWidget {
  const _RecipePreviewSheet({required this.recipe});

  final Recipe recipe;

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.7,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (context, controller) {
        return Container(
          decoration: const BoxDecoration(
            color: Color(0xFF1E142A),
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 12),
              Center(
                child: Container(
                  width: 48,
                  height: 5,
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  controller: controller,
                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(18),
                            child: Image.asset(
                              recipe.imageAsset,
                              width: 120,
                              height: 120,
                              fit: BoxFit.cover,
                            ),
                          ),
                          const SizedBox(width: 18),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  recipe.name,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 22,
                                    fontWeight: FontWeight.w700,
                                    decoration: TextDecoration.none,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  recipe.category,
                                  style: const TextStyle(
                                    color: Colors.white60,
                                    fontSize: 14,
                                    decoration: TextDecoration.none,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      Text(
                        recipe.description,
                        style: const TextStyle(color: Colors.white70, fontSize: 15, height: 1.4),
                      ),
                      const SizedBox(height: 24),
                      const _SectionTitle(title: 'Ingredients'),
                      const SizedBox(height: 8),
                      ...recipe.ingredients.map(
                        (ingredient) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('• ', style: TextStyle(color: Colors.white60, fontSize: 15)),
                              Expanded(
                                child: Text(
                                  ingredient,
                                  style: const TextStyle(color: Colors.white, fontSize: 15, height: 1.2),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      const _SectionTitle(title: 'Steps'),
                      const SizedBox(height: 8),
                      ...recipe.steps.asMap().entries.map(
                        (entry) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${entry.key + 1}. ',
                                style: const TextStyle(color: Colors.orangeAccent, fontSize: 15),
                              ),
                              Expanded(
                                child: Text(
                                  entry.value,
                                  style: const TextStyle(color: Colors.white, fontSize: 15, height: 1.3),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SummaryBoard extends StatelessWidget {
  const _SummaryBoard({required this.metrics});
  final List<_SummaryMetric> metrics;

  @override
  Widget build(BuildContext context) {
    final bool isWide = MediaQuery.of(context).size.width > 520;
    final int crossAxisCount = isWide ? 3 : 2;

    return GridView.builder(
      primary: false,
      padding: EdgeInsets.zero,
      physics: const NeverScrollableScrollPhysics(),
      shrinkWrap: true,

      itemCount: metrics.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,
        mainAxisSpacing: 16,
        crossAxisSpacing: 16,
        mainAxisExtent: 160, 
      ),
      itemBuilder: (context, index) {
        final metric = metrics[index];
        return Container(
          decoration: _cardDecoration,
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: metric.accent.withValues(alpha: 0.18),
                    border: Border.all(color: metric.accent.withValues(alpha: 0.45)),
                  ),
                  child: Icon(metric.icon, color: metric.accent, size: 26),
                ),
                const SizedBox(height: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      metric.label,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 13,
                        decoration: TextDecoration.none,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      metric.value,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                        decoration: TextDecoration.none,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _HighlightBanner extends StatelessWidget {
  const _HighlightBanner({required this.category});

  final _CategoryStat category;

  @override
  Widget build(BuildContext context) {
    final percentage = (category.progressRatio * 100).clamp(0, 100).toStringAsFixed(0);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: _cardDecoration.copyWith(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF623CEA),
            Color(0xFFB968EA),
          ],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Signature Category',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 14,
              decoration: TextDecoration.none,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            category.category,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.w700,
              decoration: TextDecoration.none,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '$percentage% menu mastered',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              decoration: TextDecoration.none,
            ),
          ),
          const SizedBox(height: 12),
          LinearProgressIndicator(
            value: category.progressRatio,
            borderRadius: BorderRadius.circular(12),
            backgroundColor: Colors.white.withValues(alpha: 0.25),
            minHeight: 10,
            valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFFE6FF70)),
          ),
        ],
      ),
    );
  }
}

class _CategoryProgressGrid extends StatelessWidget {
  const _CategoryProgressGrid({required this.stats});
  final List<_CategoryStat> stats;

  @override
  Widget build(BuildContext context) {
    final bool isWide = MediaQuery.of(context).size.width > 520;
    final int crossAxisCount = isWide ? 3 : 2;

    return GridView.builder(
      primary: false,
      padding: EdgeInsets.zero,
      physics: const NeverScrollableScrollPhysics(),
      shrinkWrap: true,
      itemCount: stats.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
        mainAxisExtent: 80,
      ),
      itemBuilder: (context, index) {
        final stat = stats[index];
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
          decoration: _cardDecoration,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    stat.category,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      decoration: TextDecoration.none,
                    ),
                  ),
                  Text(
                    '${stat.cooked}/${stat.total}',
                    style: const TextStyle(
                      color: Colors.white60,
                      fontSize: 14,
                      decoration: TextDecoration.none,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: LinearProgressIndicator(
                  value: stat.progressRatio,
                  minHeight: 8,
                  backgroundColor: Colors.white12,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    Color.lerp(const Color(0xFFFF6E6E), const Color(0xFF6DD3FF), stat.progressRatio)
                        ?? const Color(0xFF6DD3FF),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _RecipeShowcase extends StatelessWidget {
  const _RecipeShowcase({
    required this.recipes,
    required this.ctaLabel,
    this.showPrice = false,
    this.onRecipeTap,
  });

  final List<Recipe> recipes;
  final String ctaLabel;
  final bool showPrice;
  final ValueChanged<Recipe>? onRecipeTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: recipes
          .map(
            (recipe) => Container(
              margin: const EdgeInsets.only(bottom: 14),
              decoration: _cardDecoration,
              child: Material(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(24),
                clipBehavior: Clip.hardEdge,
                child: InkWell(
                  borderRadius: BorderRadius.circular(24),
                  onTap: onRecipeTap != null ? () => onRecipeTap!(recipe) : null,
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: Image.asset(
                            recipe.imageAsset,
                            width: 72,
                            height: 72,
                            fit: BoxFit.cover,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                recipe.name,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w600,
                                  decoration: TextDecoration.none,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  Text(
                                    recipe.category,
                                    style: const TextStyle(
                                      color: Colors.white60,
                                      fontSize: 14,
                                      decoration: TextDecoration.none,
                                    ),
                                  ),
                                  const Spacer(),
                                  Text(
                                    showPrice ? '$ctaLabel ${recipe.price}' : ctaLabel,
                                    style: const TextStyle(
                                      color: Colors.white70,
                                      fontSize: 14,
                                      decoration: TextDecoration.none,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          )
          .toList(growable: false),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Text(
        title,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 24,
          fontWeight: FontWeight.w700,
          decoration: TextDecoration.none,
        ),
      ),
    );
  }
}

class _EmptyHint extends StatelessWidget {
  const _EmptyHint({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: _cardDecoration,
      child: Text(
        message,
        textAlign: TextAlign.center,
        style: const TextStyle(
          color: Colors.white70,
          fontSize: 15,
          decoration: TextDecoration.none,
        ),
      ),
    );
  }
}

class _SummaryMetric {
  const _SummaryMetric({
    required this.label,
    required this.value,
    required this.icon,
    required this.accent,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color accent;
}

class _CategoryStat {
  _CategoryStat({
    required this.category,
    required this.total,
    required this.cooked,
  });

  final String category;
  final int total;
  final int cooked;

  double get progressRatio => total == 0 ? 0 : cooked / total;
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, color: Colors.redAccent, size: 42),
            const SizedBox(height: 16),
            Text(
              'Something went wrong:\n$message',
              style: const TextStyle(
                color: Colors.white70,
                decoration: TextDecoration.none,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

const BoxDecoration _cardDecoration = BoxDecoration(
  color: Color(0xAA1F1039),
  borderRadius: BorderRadius.all(Radius.circular(24)),
  border: Border.fromBorderSide(BorderSide(color: Color(0x33FFFFFF))),
  boxShadow: [
    BoxShadow(color: Color(0x66000000), blurRadius: 18, offset: Offset(0, 8)),
  ],
);
