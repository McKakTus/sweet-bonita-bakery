import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../helpers/image_paths.dart';
import '../models/player_progress.dart';
import '../models/recipe.dart';
import '../models/user_recipe.dart';
import '../providers/player_progress_provider.dart';
import '../providers/recipe_providers.dart';
import '../providers/storage_providers.dart';
import '../providers/user_recipes_provider.dart';
import '../widgets/header.dart';
import '../widgets/primary_button.dart';
import '../widgets/stroke_text.dart';
import '../widgets/snackbar.dart';
import '../widgets/outlined_text.dart';
import '../widgets/bottom_navbar.dart';

import 'create_account_screen.dart';
import 'login_screen.dart';
import 'user_recipe_form_screen.dart';
import 'home_screen.dart';
import 'spin_screen.dart';
import 'settings_screen.dart';
import 'recipe_shop_screen.dart';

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
    final userRecipesAsync = ref.watch(userRecipesControllerProvider);

    return Stack(
      fit: StackFit.expand,
      children: [
        ImageFiltered(
          imageFilter: ImageFilter.blur(sigmaX: 2, sigmaY: 2),
          child: Image.asset(Images.backgroundC, fit: BoxFit.cover),
        ),

        Scaffold(
          backgroundColor: Colors.transparent,
          extendBody: true,
          bottomNavigationBar: SafeArea(
            top: false,
            bottom: false,
            minimum: EdgeInsets.zero,
            child: BottomNavbar(
              current: NavItem.stats,
              onTap: _handleNavTap,
            ),
          ),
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
                  data: (recipes) => userRecipesAsync.when(
                    loading: () => const Center(child: CircularProgressIndicator()),
                    error: (error, _) => _ErrorState(message: error.toString()),
                    data: (userRecipes) => _DashboardContent(
                      profile: profile,
                      progress: progress,
                      recipes: recipes,
                      userRecipes: userRecipes,
                      onResetPressed: () => _handleReset(context),
                      onRecipeTap: (recipe) => _openRecipe(context, recipe),
                      onUserRecipeTap: (recipe) => _openUserRecipe(recipe),
                    ),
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
          barrierDismissible: false,
          builder: (context) {
            return Dialog(
              backgroundColor: Colors.transparent,
              insetPadding: const EdgeInsets.symmetric(horizontal: 24),
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(40),
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0xFFFDF5FF),
                      Color(0xFFFFE3F1),
                    ],
                  ),
                  border: Border.all(
                    color: const Color(0xFFFF93C0).withValues(alpha: 0.35),
                    width: 1.6,
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x22000000),
                      blurRadius: 28,
                      offset: Offset(0, 18),
                    ),
                  ],
                ),
                padding: const EdgeInsets.fromLTRB(28, 32, 28, 28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 74,
                      height: 74,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            Color(0xFFFFF5FB),
                            Color(0xFFFF8DAF),
                          ],
                          center: Alignment.center,
                          radius: 0.72,
                          stops: [0.45, 1],
                        ),
                      ),
                      child: const Icon(
                        Icons.refresh,
                        color: Color(0xFFB53676),
                        size: 36,
                      ),
                    ),
                    const SizedBox(height: 20),
                    const StrokeText(
                      text: 'Reset Progress?',
                      fontSize: 30,
                      strokeWidth: 2.4,
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'This will clear cooked recipes, XP, and coins.\nAre you sure you want to start fresh?',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Color(0xFF5D4C73),
                        fontSize: 16,
                        height: 1.35,
                        decoration: TextDecoration.none,
                      ),
                    ),
                    const SizedBox(height: 28),
                    PrimaryButton(
                      label: 'Reset now',
                      fontSize: 24,
                      backgroundAsset: Images.buttonPink,
                      strokeColor: const Color(0xFFC92B7F),
                      onPressed: () => Navigator.of(context).pop(true),
                    ),
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(false),
                      child: const OutlinedText(
                        text: 'Keep my progress',
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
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

  void _handleNavTap(NavItem item) {
    if (item == NavItem.stats) return;
    switch (item) {
      case NavItem.home:
        Navigator.of(context).pushNamed(HomeScreen.routeName);
        return;
      case NavItem.shop:
        Navigator.of(context).pushNamed(RecipeShopScreen.routeName);
        break;
      case NavItem.wheel:
        Navigator.of(context).pushNamed(SpinScreen.routeName);
        break;
      case NavItem.stats:
        break;
      case NavItem.settings:
        Navigator.of(context).pushNamed(SettingsScreen.routeName);
        break;
    }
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

  Future<void> _openRecipe(
    BuildContext context,
    Recipe recipe, {
    VoidCallback? onEdit,
  }) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.55),
      builder: (context) {
        return RecipePreviewSheet(
          recipe: recipe,
          onEdit: onEdit,
        );
      },
    );
  }

  Future<void> _openUserRecipe(UserRecipe recipe) async {
    await _openRecipe(
      context,
      recipe.toRecipe(),
      onEdit: () => _navigateToEditRecipe(recipe),
    );
  }

  Future<void> _navigateToEditRecipe(UserRecipe recipe) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => UserRecipeFormScreen(initialRecipe: recipe),
      ),
    );
  }
}

class _DashboardContent extends StatelessWidget {
  const _DashboardContent({
    required this.profile,
    required this.progress,
    required this.recipes,
    required this.userRecipes,
    required this.onResetPressed,
    required this.onRecipeTap,
    required this.onUserRecipeTap,
  });

  final ProfileData profile;
  final PlayerProgress progress;
  final List<Recipe> recipes;
  final List<UserRecipe> userRecipes;
  final VoidCallback onResetPressed;
  final ValueChanged<Recipe> onRecipeTap;
  final ValueChanged<UserRecipe> onUserRecipeTap;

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
    final topCooked = List<Recipe>.from(cookedRecipes)
      ..sort(
        (a, b) => _difficultyRank(b.difficulty) - _difficultyRank(a.difficulty),
      );

    final showcaseCooked = topCooked.take(3).toList(growable: false);
    final showcaseLocked = lockedRecipes.take(3).toList(growable: false);

    final customRecipes = List<UserRecipe>.from(userRecipes)
      ..sort(
        (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
      );

    final summaryMetrics = [
      _SummaryMetric(
        label: 'Coins',
        value: progress.chips.toString(),
        asset: Images.coin,
        accent: const Color(0xFFFFAF28),
      ),
      _SummaryMetric(
        label: 'XP',
        value: progress.xp.toString(),
        asset: Images.xp,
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
            padding: const EdgeInsets.fromLTRB(24, 28, 24, 140),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const StrokeText(
                  text: 'Statistics Overview',
                  fontSize: 42,
                  strokeColor: Color(0xFF00B8D3),
                  shadowColor: Color(0xFF00B8D3),
                ),
                const SizedBox(height: 16),
                const StrokeText(
                  text: 'See how your bakery is growing, which categories you have mastered, and what to cook next',
                  fontSize: 18,
                  height: 1.2,
                  fillColor: Color(0xFF00B8D3),
                  strokeColor: Color(0xFFFFFFFF),
                  shadowColor: Color(0xFFFFFFFF),
                  strokeWidth: 2,
                  shadowOffset: Offset(0, 2),
                ),
                const SizedBox(height: 28),
                const _SectionTitle(title: 'Chef Specials'),
                const SizedBox(height: 16),
                if (showcaseCooked.isEmpty)
                  const _EmptyHint(
                    message: 'You haven\'t cooked anything yet. Spin the wheel to fire up your first recipe!',
                  )
                else
                  _RecipeShowcase(
                    recipes: showcaseCooked,
                    ctaLabel: 'Cooked',
                    onRecipeTap: onRecipeTap,
                  ),
                const SizedBox(height: 18),
                const _SectionTitle(title: 'Next Unlock Goals'),
                const SizedBox(height: 16),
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
                const SizedBox(height: 16),
                const _SectionTitle(title: 'My Recipes'),
                const SizedBox(height: 16),
                if (customRecipes.isEmpty)
                  _EmptyHint(
                    message: 'You haven\'t created any recipes yet. Add your signature bake to share it here!',
                    trailing: PrimaryButton(
                      label: 'Create recipe',
                      fontSize: 24,
                      strokeColor: Color(0xFFC92B7F),
                      backgroundAsset: Images.buttonPink,
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const UserRecipeFormScreen(),
                          ),
                        );
                      },
                    ),
                  )
                else
                  _UserRecipeList(
                    recipes: customRecipes,
                    onTap: onUserRecipeTap,
                  ),
                const SizedBox(height: 18),
                if (categoryStats.isNotEmpty) ...[
                  const _SectionTitle(title: 'Category Oven Heat'),
                  const SizedBox(height: 16),
                  _CategoryProgressGrid(stats: categoryStats),
                ],
                const SizedBox(height: 28),
                const _SectionTitle(title: 'Bakery Stats Overview'),
                const SizedBox(height: 16),
                _SummaryBoard(metrics: summaryMetrics),
                const SizedBox(height: 32),
                PrimaryButton(
                  label: 'Reset Progress',
                  onPressed: onResetPressed,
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
}

class RecipePreviewSheet extends StatelessWidget {
  const RecipePreviewSheet({required this.recipe, this.onEdit, super.key});

  final Recipe recipe;
  final VoidCallback? onEdit;

  static Future<void> show(BuildContext context, Recipe recipe, {VoidCallback? onEdit}) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true, 
      backgroundColor: Colors.transparent,
      builder: (context) {
        return RecipePreviewSheet(
          recipe: recipe,
          onEdit: onEdit,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return FractionallySizedBox(
      heightFactor: 0.8,
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(36)),
        child: Stack(
          fit: StackFit.expand,
          children: [
            ImageFiltered(
              imageFilter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
              child: const DecoratedBox(
                decoration: BoxDecoration(
                  image: DecorationImage(
                    image: AssetImage(Images.backgroundC),
                    fit: BoxFit.cover,
                  ),
                ),
              ),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.06),
              ),
            ),
            _RecipeContent(
              recipe: recipe,
              onEdit: onEdit,
            ),
          ],
        ),
      ),
    );
  }
}

class _RecipeContent extends StatelessWidget {
  const _RecipeContent({
    required this.recipe,
    this.onEdit,
    super.key,
  });

  final Recipe recipe;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const SizedBox(height: 16),
        Container(
          width: 52,
          height: 6,
          decoration: BoxDecoration(
            color: Colors.black12,
            borderRadius: BorderRadius.circular(999),
          ),
        ),
        const SizedBox(height: 18),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    StrokeText(
                      text: recipe.name,
                      fontSize: 32,
                      strokeWidth: 2.5,
                    ),
                    const SizedBox(height: 16),
                    _InfoChip(label: recipe.category),
                  ],
                ),
                const SizedBox(height: 16),

                OutlinedText(
                  text: recipe.description,
                  fontSize: 20,
                  height: 1.4,
                ),
                const SizedBox(height: 28),

                _SectionTitle(title: 'Ingredients'),
                const SizedBox(height: 12),
                ...recipe.ingredients.map(
                  (ingredient) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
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
                            fillColor: Colors.white,
                            strokeColor: const Color(0xFF00B8D3),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 28),

                _SectionTitle(title: 'Steps'),
                const SizedBox(height: 12),
                ...recipe.steps.asMap().entries.map(
                  (entry) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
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
                            fillColor: Colors.white,
                            strokeColor: const Color(0xFF00B8D3),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 32),

                if (onEdit != null) ...[
                  const SizedBox(height: 32),
                  PrimaryButton(
                    label: 'Edit recipe',
                    onPressed: () {
                      Navigator.of(context).pop();
                      onEdit?.call();
                    },
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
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
        mainAxisExtent: 162, 
      ),
      itemBuilder: (context, index) {
        final metric = metrics[index];
        return Container(
          decoration: _lightCardDecoration.copyWith(color: Colors.white),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: metric.accent.withValues(alpha: 0.18),
                  border: Border.all(
                    color: metric.accent.withValues(alpha: 0.45),
                    width: 2,
                  ),
                ),
                child: Center(
                  child: metric.asset != null
                      ? Image.asset(
                          metric.asset!,
                          width: metric.glyphSize,
                          height: metric.glyphSize,
                          fit: metric.assetFit,
                          color: metric.assetColor,
                        )
                      : Icon(
                          metric.icon,
                          color: metric.accent,
                          size: metric.glyphSize,
                        ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                metric.label,
                style: const TextStyle(
                  color: Color(0xFF73658C),
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  decoration: TextDecoration.none,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 6),
              StrokeText(
                text: metric.value,
                fontSize: 26,
                strokeWidth: 2,
              ),
            ],
          ),
        );
      },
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
        mainAxisExtent: 77,
      ),
      itemBuilder: (context, index) {
        final stat = stats[index];
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
          decoration: _lightCardDecoration.copyWith(color: Colors.white),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  StrokeText(
                    text: stat.category,
                    fontSize: 20,
                    strokeWidth: 2,
                    shadowOffset: Offset(0, 2),
                  ),
                  Text(
                    '${stat.cooked}/${stat.total}',
                    style: const TextStyle(
                      color: Color(0xFF73658C),
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      decoration: TextDecoration.none,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: LinearProgressIndicator(
                  value: stat.progressRatio,
                  minHeight: 8,
                  backgroundColor: const Color(0xFFE6E1F5),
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
            (recipe) => _FeaturedRecipeCard(
              recipe: recipe,
              ctaLabel: ctaLabel,
              showPrice: showPrice,
              onTap: onRecipeTap,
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
      child: StrokeText(
        text: title,
        fontSize: 24,
        strokeWidth: 2,
        shadowOffset: Offset(0, 2),
      ),
    );
  }
}

class _EmptyHint extends StatelessWidget {
  const _EmptyHint({required this.message, this.trailing});

  final String message;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 24),
      decoration: _lightCardDecoration.copyWith(color: Colors.white),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Color(0xFF716191),
              fontSize: 15,
              height: 1.35,
              decoration: TextDecoration.none,
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(height: 18),
            trailing!,
          ],
        ],
      ),
    );
  }
}

class _SummaryMetric {
  const _SummaryMetric({
    required this.label,
    required this.value,
    required this.accent,
    this.icon,
    this.asset,
    this.assetColor,
    this.assetFit = BoxFit.contain,
    this.glyphSize = 26,
  }) : assert(
          icon != null || asset != null,
          'Either icon or asset must be provided.',
        );

  final String label;
  final String value;
  final IconData? icon;
  final String? asset;
  final Color? assetColor;
  final BoxFit assetFit;
  final double glyphSize;
  final Color accent;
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
        border: Border.all(color: const Color(0xFFFF699E).withValues(alpha: 0.66), width: 1.8),
      ),
      child: OutlinedText(
        text: label,
        fillColor: const Color(0xFFFFFFFF),
        strokeColor: const Color(0xFFFF699E),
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
        border: Border.all(color: const Color(0x66FFFFFF)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset(icon, width: 22, height: 22),
          const SizedBox(width: 8),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w600,
              decoration: TextDecoration.none,
            ),
          ),
        ],
      ),
    );
  }
}

class _UserRecipeList extends StatelessWidget {
  const _UserRecipeList({
    required this.recipes,
    required this.onTap,
  });

  final List<UserRecipe> recipes;
  final ValueChanged<UserRecipe> onTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: recipes
          .map(
            (recipe) => _UserRecipeCard(
              recipe: recipe,
              onTap: () => onTap(recipe),
            ),
          )
          .toList(growable: false),
    );
  }
}


class _UserRecipeCard extends StatelessWidget {
  const _UserRecipeCard({
    required this.recipe,
    required this.onTap,
    this.trailing,
  });

  final UserRecipe recipe;
  final VoidCallback onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: _lightCardDecoration,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(36),
        clipBehavior: Clip.hardEdge,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 22),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _DecoratedRecipeAvatar(assetPath: recipe.imageAsset),
                const SizedBox(width: 20),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          OutlinedText(
                            text: recipe.category,
                            fontSize: 16,
                          ),
                          const Spacer(),
                          if (trailing != null) trailing!,
                        ],
                      ),
                      const SizedBox(height: 8),
                      StrokeText(
                        text: recipe.name,
                        fontSize: 22,
                        height: 1.2,
                        strokeWidth: 3,
                        shadowOffset: Offset(0, 3),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        recipe.description,
                        style: const TextStyle(
                          color: Color(0xFF5D6070),
                          fontSize: 15,
                          height: 1.3,
                          decoration: TextDecoration.none,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DecoratedRecipeAvatar extends StatelessWidget {
  const _DecoratedRecipeAvatar({required this.assetPath});

  final String assetPath;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 110,
      height: 110,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const RadialGradient(
          colors: [
            Color(0xFFFFFFFF),
            Color(0xFFFF699E),
          ],
          center: Alignment.center,
          radius: 0.75,
          stops: [0.45, 1],
        ),
        border: Border.all(color: Colors.white30, width: 3),
      ),
      padding: const EdgeInsets.all(8),
      child: ClipOval(
        child: Image.asset(
          assetPath,
          fit: BoxFit.cover,
        ),
      ),
    );
  }
}

const BoxDecoration _lightCardDecoration = BoxDecoration(
  color: Color(0xE6FFFFFF),
  border: Border.fromBorderSide(BorderSide(color: Color(0xFFD8D5EA))),
  borderRadius: BorderRadius.all(Radius.circular(36)),
);

class _FeaturedRecipeCard extends StatelessWidget {
  const _FeaturedRecipeCard({
    required this.recipe,
    required this.ctaLabel,
    required this.showPrice,
    this.onTap,
  });

  final Recipe recipe;
  final String ctaLabel;
  final bool showPrice;
  final ValueChanged<Recipe>? onTap;

  @override
  Widget build(BuildContext context) {
    final VoidCallback tapHandler =
        onTap != null ? () => onTap!(recipe) : () {};

    return _UserRecipeCard(
      recipe: UserRecipe(
        id: recipe.id,
        name: recipe.name,
        category: recipe.category,
        description: recipe.description,
        ingredients: recipe.ingredients,
        steps: recipe.steps,
        imageAsset: recipe.imageAsset,
      ),
      onTap: tapHandler,
      trailing: OutlinedText(
        text: showPrice ? '$ctaLabel ${recipe.price}' : ctaLabel,
        fillColor: const Color(0xFFC92B7F),
        fontSize: 14,
      ),
    );
  }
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
