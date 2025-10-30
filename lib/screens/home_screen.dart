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
import '../widgets/bottom_navbar.dart';
import '../widgets/primary_button.dart';
import '../widgets/stroke_text.dart';
import '../widgets/outlined_text.dart';

import 'profile_screen.dart';
import 'recipe_shop_screen.dart';
import 'settings_screen.dart';
import 'spin_screen.dart';
import 'stats_screen.dart';
import 'user_recipe_form_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  static const routeName = '/home';

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  String _selectedCategory = 'All';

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
          extendBody: true,
          bottomNavigationBar: SafeArea(
            top: false,
            bottom: false,
            minimum: EdgeInsets.zero,
            child: BottomNavbar(
              current: NavItem.home,
              onTap: _handleNavTap,
            ),
          ),
          body: profileAsync.when(
            data: (profile) {
              if (profile == null) {
                return _buildMissingProfile(context);
              }
              return progressAsync.when(
                data: (progress) => recipesAsync.when(
                  data: (recipes) =>
                      _buildContent(context, profile, progress, recipes),
                  loading: _buildLoading,
                  error: (error, _) => _buildError(error.toString()),
                ),
                loading: _buildLoading,
                error: (error, _) => _buildError(error.toString()),
              );
            },
            loading: _buildLoading,
            error: (error, _) => _buildError(error.toString()),
          ),
        ),
      ],
    );
  }

  Widget _buildContent(
    BuildContext context,
    ProfileData profile,
    PlayerProgress progress,
    List<Recipe> allRecipes,
  ) {
    final categories = _buildCategories(allRecipes);
    final selected = _ensureSelectedCategory(categories);
    final visibleRecipes = _filterRecipesForCategory(selected, allRecipes);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ProfileHeader(
          userName: profile.name,
          avatarIndex: profile.avatarIndex,
          progress: progress,
          onStatsTap: () =>
              Navigator.of(context).pushNamed(StatsScreen.routeName),
          showBackButton: false,
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 28, 24, 140),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const StrokeText(
                  text: "Today's Picks",
                  fontSize: 42,
                  strokeColor: Color(0xFF00B8D3),
                  shadowColor: Color(0xFF00B8D3),
                ),
                const SizedBox(height: 12),
                const StrokeText(
                  text: 'Choose a category and preview the sweetest creations waiting for you',
                  fontSize: 18,
                  height: 1.2,
                  fillColor: Color(0xFF00B8D3),
                  strokeColor: Color(0xFFFFFFFF),
                  shadowColor: Color(0xFFFFFFFF),
                  strokeWidth: 2,
                  shadowOffset: Offset(0, 2),
                ),
                const SizedBox(height: 22),
                _CategorySelector(
                  categories: categories,
                  selected: selected,
                  onSelected: (value) {
                    if (value == _selectedCategory) return;
                    setState(() => _selectedCategory = value);
                  },
                ),
                const SizedBox(height: 24),
                if (visibleRecipes.isEmpty)
                  const _EmptyRecipesState()
                else
                  Column(
                    children: [
                      for (var i = 0; i < visibleRecipes.length; i++) ...[
                        _HomeRecipeCard(
                          recipe: visibleRecipes[i],
                          alignLeft: i.isEven,
                        ),
                        if (i != visibleRecipes.length - 1) const SizedBox(height: 24),
                      ],
                    ],
                  ),
                const SizedBox(height: 32),
                PrimaryButton(
                  label: 'Spin the Wheel',
                  onPressed: () =>
                      Navigator.of(context).pushNamed(SpinScreen.routeName),
                ),
                const SizedBox(height: 16),
                PrimaryButton(
                  label: 'Create Recipe',
                  backgroundAsset: Images.buttonPink,
                  strokeColor: Color(0xFFC92B7F),
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const UserRecipeFormScreen(),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLoading() {
    return const Center(child: CircularProgressIndicator());
  }

  Widget _buildError(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline_rounded, color: Colors.white70),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white70, fontSize: 16),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMissingProfile(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Set up your baker profile to unlock today\'s recommendations.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white70, fontSize: 18),
            ),
            const SizedBox(height: 20),
            PrimaryButton(
              label: 'Create profile',
              onPressed: () =>
                  Navigator.of(context).pushNamed(ProfileScreen.routeName),
              uppercase: false,
            ),
          ],
        ),
      ),
    );
  }

  void _handleNavTap(NavItem item) {
    if (item == NavItem.home) return;
    switch (item) {
      case NavItem.home:
        return;
      case NavItem.shop:
        Navigator.of(context).pushNamed(RecipeShopScreen.routeName);
        break;
      case NavItem.wheel:
        Navigator.of(context).pushNamed(SpinScreen.routeName);
        break;
      case NavItem.stats:
        Navigator.of(context).pushNamed(StatsScreen.routeName);
        break;
      case NavItem.settings:
        Navigator.of(context).pushNamed(SettingsScreen.routeName);
        break;
    }
  }

  List<String> _buildCategories(List<Recipe> recipes) {
    final categories = <String>['All'];
    for (final recipe in recipes) {
      final category = recipe.category.isNotEmpty ? recipe.category : 'Special';
      if (!categories.contains(category)) {
        categories.add(category);
      }
    }
    return categories;
  }

  String _ensureSelectedCategory(List<String> categories) {
    if (_selectedCategory == 'All') {
      return 'All';
    }
    if (categories.contains(_selectedCategory)) {
      return _selectedCategory;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() => _selectedCategory = 'All');
    });
    return 'All';
  }

  List<Recipe> _filterRecipesForCategory(
    String category,
    List<Recipe> recipes,
  ) {
    if (recipes.isEmpty) return const [];
    if (category == 'All') {
      return recipes.take(4).toList();
    }
    final filtered = recipes
        .where(
          (recipe) => recipe.category.toLowerCase() == category.toLowerCase(),
        )
        .toList();
    return filtered.take(3).toList();
  }
}

class _CategorySelector extends StatelessWidget {
  const _CategorySelector({
    required this.categories,
    required this.selected,
    required this.onSelected,
  });

  final List<String> categories;
  final String selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final category in categories)
            Padding(
              padding: EdgeInsets.only(
                right: category == categories.last ? 0 : 6,
              ),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onSelected(category),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      StrokeText(
                        text: category,
                        strokeColor: selected == category
                            ? Color(0xFFFF699E)
                            : Color(0xFF00B8D3).withOpacity(0.5),
                        shadowColor: selected == category 
                            ? Color(0xFFFF699E)
                            : Color(0xFF00B8D3).withOpacity(0.5),    
                        fontSize: 22,
                        strokeWidth: 3,
                        shadowOffset: Offset(0, 3),
                      ),
                      const SizedBox(height: 8),
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        height: 3,
                        width: selected == category ? 36 : 0,
                        decoration: BoxDecoration(
                          color: selected == category
                              ? colorScheme.primary
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _HomeRecipeCard extends StatelessWidget {
  const _HomeRecipeCard({required this.recipe, required this.alignLeft});

  final Recipe recipe;
  final bool alignLeft;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = theme.colorScheme.primary;
    final categoryLabel = (recipe.category.isNotEmpty
            ? recipe.category
            : "Sweet snack")
        .toLowerCase();
    final String? priceLabel =
        recipe.price > 0 ? "${recipe.price}" : null;

    final EdgeInsets textPadding = alignLeft
        ? const EdgeInsets.fromLTRB(180, 32, 30, 36)
        : const EdgeInsets.fromLTRB(30, 32, 180, 36);

    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: 220),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white60,
                borderRadius: BorderRadius.circular(44),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x14000000),
                    blurRadius: 34,
                    offset: Offset(0, 18),
                  ),
                ],
              ),
            ),
          ),
          Align(
            alignment:
                alignLeft ? Alignment.centerRight : Alignment.centerLeft,
            child: Padding(
              padding: textPadding,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      OutlinedText(
                        text: categoryLabel,
                        fontSize: 16,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 12),
                      StrokeText(
                        text: recipe.name,
                        fontSize: 28,
                        height: 1.2,
                        maxLines: 3,
                      ),
                      if (priceLabel != null) ...[
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Image.asset(
                              Images.coin,
                              width: 20,
                              height: 20,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              priceLabel,
                              style: TextStyle(
                                color: accent,
                                fontSize: 22,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),
          _buildProductImage(),
        ],
      ),
    );
  }

  Widget _buildProductImage() {
    final Alignment alignment =
        alignLeft ? Alignment.centerLeft : Alignment.centerRight;
    final Offset offset =
        alignLeft ? const Offset(-36, 0) : const Offset(36, 0);

    return Positioned.fill(
      child: Align(
        alignment: alignment,
        child: Transform.translate(
          offset: offset,
          child: Container(
            width: 192,
            height: 192,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white38, width: 3),
              gradient: const RadialGradient(
                colors: [
                  Color(0xFFFFFFFF),
                  Color(0xFFFF699E),
                ],
                center: Alignment.center,
                radius: 0.75,
                stops: [0.45, 1.0],
              ),
            ),
            child: ClipOval(
              child: Image.asset(
                recipe.imageAsset,
                fit: BoxFit.cover,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyRecipesState extends StatelessWidget {
  const _EmptyRecipesState();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: const Color(0x33232522),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0x44D8D5EA)),
      ),
      child: const Text(
        'No recipes in this category yet. Keep unlocking delicious surprises!',
        textAlign: TextAlign.center,
        style: TextStyle(color: Colors.white70, fontSize: 16),
      ),
    );
  }
}
