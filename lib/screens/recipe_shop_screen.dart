import 'dart:ui';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../helpers/image_paths.dart';
import '../models/player_progress.dart';
import '../models/recipe.dart';
import '../providers/player_progress_provider.dart';
import '../providers/recipe_providers.dart';
import '../providers/storage_providers.dart';
import '../widgets/header.dart';
import '../widgets/snackbar.dart';
import '../widgets/primary_button.dart';
import '../widgets/stroke_text.dart';
import '../widgets/outlined_text.dart';
import '../widgets/bottom_navbar.dart';

import 'stats_screen.dart';
import 'home_screen.dart';
import 'settings_screen.dart';
import 'spin_screen.dart';

class RecipeShopScreen extends ConsumerStatefulWidget {
  const RecipeShopScreen({super.key});

  static const routeName = '/recipe-shop';

  @override
  ConsumerState<RecipeShopScreen> createState() => _RecipeShopScreenState();
}

class _RecipeShopScreenState extends ConsumerState<RecipeShopScreen> {
  final Set<String> _pending = <String>{};
  static const int _pageSize = 10;

  late final ScrollController _scrollController;
  List<Recipe> _allLockedRecipes = <Recipe>[];
  List<String> _lockedRecipeIds = <String>[];
  int _visibleCount = 0;

  bool get _hasMore => _visibleCount < _allLockedRecipes.length;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController()..addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final profileAsync = ref.watch(activeProfileProvider);
    final progressAsync = ref.watch(playerProgressProvider);
    final lockedAsync = ref.watch(lockedRecipesProvider);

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
              current: NavItem.shop,
              onTap: _handleNavTap,
            ),
          ),
          body: profileAsync.when(
            data: (profile) {
              if (profile == null) {
                return const Center(child: CircularProgressIndicator());
              }
              return progressAsync.when(
                data: (progress) => lockedAsync.when(
                  data: (recipes) {
                    _scheduleRecipeSync(recipes);
                    return _buildContent(context, profile, progress);
                  },
                  loading: () => const Center(child: CircularProgressIndicator()),
                  error: (error, _) => _ErrorState(message: error.toString()),
                ),
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, _) => _ErrorState(message: error.toString()),
              );
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, _) => _ErrorState(message: error.toString()),
          ),
        ),
      ],
    );
  }

  Widget _buildContent(
    BuildContext context,
    ProfileData profile,
    PlayerProgress progress,
  ) {
    return Column(
      children: [
        ProfileHeader(
          userName: profile.name,
          avatarIndex: profile.avatarIndex,
          progress: progress,
          onStatsTap: () => Navigator.of(context).pushNamed(StatsScreen.routeName),
          showBackButton: true,
        ),
        Expanded(
          child: CustomScrollView(
            physics: const BouncingScrollPhysics(),
            controller: _scrollController,
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(24, 28, 24, 28),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      StrokeText(
                        text: 'Recipe Shop',
                        fontSize: 42,
                        strokeColor: Color(0xFF00B8D3),
                        shadowColor: Color(0xFF00B8D3),
                      ),
                      SizedBox(height: 16),
                      StrokeText(
                        text: 'Spend your coins on fresh bakes to expand the menu',
                        fontSize: 18,
                        height: 1.2,
                        fillColor: Color(0xFF00B8D3),
                        strokeColor: Color(0xFFFFFFFF),
                        shadowColor: Color(0xFFFFFFFF),
                        strokeWidth: 2,
                        shadowOffset: Offset(0, 2),
                      ),
                    ],
                  ),
                ),
              ),
              if (_allLockedRecipes.isEmpty)
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  sliver: SliverToBoxAdapter(
                    child: Container(
                      padding: const EdgeInsets.all(24),
                      decoration: _cardDecoration,
                      child: const Text(
                        'You already own every recipe! Keep spinning to cook them all.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 16,
                          decoration: TextDecoration.none,
                        ),
                      ),
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final recipe = _allLockedRecipes[index];
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 18),
                          child: _RecipeTile(
                            recipe: recipe,
                            coins: progress.chips,
                            pending: _pending.contains(recipe.id),
                            onPurchase: () => _handlePurchase(recipe),
                          ),
                        );
                      },
                      childCount: _visibleCount,
                    ),
                  ),
                ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 140),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    children: [
                      if (_hasMore)
                        PrimaryButton(
                          label: 'Show more recipes',
                          fontSize: 24,
                          onPressed: () {
                            setState(() {
                              _visibleCount = _determineNextCount(_visibleCount);
                            });
                          },
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _scheduleRecipeSync(List<Recipe> recipes) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final newIds = recipes.map((recipe) => recipe.id).toList(growable: false);
      if (listEquals(_lockedRecipeIds, newIds)) {
        return;
      }
      setState(() {
        _allLockedRecipes = List<Recipe>.from(recipes);
        _lockedRecipeIds = newIds;
        _visibleCount = _determineNextCount(0);
      });
    });
  }

  void _handleNavTap(NavItem item) {
    if (item == NavItem.shop) return;
    switch (item) {
      case NavItem.home:
        Navigator.of(context).pushNamed(HomeScreen.routeName);
        return;
      case NavItem.shop:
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

  void _onScroll() {
    // Pagination handled by explicit button.
  }

  int _determineNextCount(int current) {
    final total = _allLockedRecipes.length;
    if (total == 0) return 0;
    final target = current == 0 ? _pageSize : current + _pageSize;
    return target.clamp(0, total).toInt();
  }

  Future<void> _handlePurchase(Recipe recipe) async {
    setState(() => _pending.add(recipe.id));
    final notifier = ref.read(playerProgressProvider.notifier);
    final success = await notifier.purchaseRecipe(
      recipeId: recipe.id,
      price: recipe.price,
    );
    if (!mounted) return;
    setState(() => _pending.remove(recipe.id));
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    if (success) {
      messenger.showSnackBar(
        buildAppSnackBar(
          '${recipe.name} unlocked! Happy baking.',
          icon: Icons.star_rounded,
          accentColor: const Color(0xFF00F5A0),
        ),
      );
      ref.invalidate(lockedRecipesProvider);
      ref.invalidate(unlockedRecipesProvider);
      ref.invalidate(playerProgressProvider);
    } else {
      messenger.showSnackBar(
        buildAppSnackBar(
          'You need ${recipe.price} coins for ${recipe.name}.',
          icon: Icons.lock_outline_rounded,
          accentColor: const Color(0xFFFF6E6E),
        ),
      );
    }
  }
}

class _RecipeTile extends StatelessWidget {
  const _RecipeTile({
    required this.recipe,
    required this.coins,
    required this.pending,
    required this.onPurchase,
  });

  final Recipe recipe;
  final int coins;
  final bool pending;
  final VoidCallback onPurchase;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final Color accent = theme.colorScheme.primary;
    final String categoryLabel = (recipe.category.isNotEmpty
            ? recipe.category
            : 'Sweet treat')
        .toLowerCase();
    final bool affordable = coins >= recipe.price;

    return Container(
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
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 28),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _ProductImage(assetPath: recipe.imageAsset),
              const SizedBox(width: 24),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    OutlinedText(
                      text: categoryLabel,
                      fontSize: 16,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 10),
                    StrokeText(
                      text: recipe.name,
                      fontSize: 28,
                      height: 1.2,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          OutlinedText(
            text: recipe.description,
            fontSize: 18,
            height: 1.4,
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Image.asset(
                Images.coin,
                width: 24,
                height: 24,
              ),
              const SizedBox(width: 6),
              Text(
                recipe.price.toString(),
                style: TextStyle(
                  color: accent,
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  decoration: TextDecoration.none,
                ),
              ),
              const Spacer(),
              SizedBox(
                width: 150,
                child: PrimaryButton(
                  label: 'Unlock',
                  backgroundAsset: Images.btnSmall,
                  enabled: affordable && !pending,
                  busy: pending,
                  fontSize: 18,
                  boxFit: BoxFit.fill,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  onPressed: affordable && !pending ? onPurchase : null,
                ),
              ),
            ],
          ),
        ],
      ),  
    );
  }
}

class _ProductImage extends StatelessWidget {
  const _ProductImage({required this.assetPath});

  final String assetPath;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 140,
      height: 140,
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
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: ClipOval(
          child: Image.asset(
            assetPath,
            fit: BoxFit.cover,
          ),
        ),
      ),
    );
  }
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
