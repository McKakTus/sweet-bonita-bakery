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

import 'stats_screen.dart';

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
            controller: _scrollController,
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(24, 32, 24, 28),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: const [
                      StrokeText(
                        text: 'RECIPE MARKET',
                        fontSize: 44,
                        strokeColor: Color(0xFFD8D5EA),
                        fillColor: Colors.white,
                        shadowColor: Color(0xFF46557B),
                        shadowBlurRadius: 2,
                        height: 1.1,
                        textAlign: TextAlign.center,
                      ),
                      SizedBox(height: 16),
                      Text(
                        'Spend your coins on fresh bakes to expand the menu.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white60,
                          fontSize: 16,
                          decoration: TextDecoration.none,
                        ),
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
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 48),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    children: [
                      if (_hasMore)
                        PrimaryButton(
                          label: 'Show more recipes',
                          onPressed: () {
                            setState(() {
                              _visibleCount = _determineNextCount(_visibleCount);
                            });
                          },
                          uppercase: false,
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
    final bool affordable = coins >= recipe.price;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: _cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Image.asset(
                  recipe.imageAsset,
                  width: 96,
                  height: 96,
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
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        decoration: TextDecoration.none,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      recipe.category,
                      style: const TextStyle(
                        color: Colors.white60,
                        fontSize: 14,
                        decoration: TextDecoration.none,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      recipe.description,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 14,
                        decoration: TextDecoration.none,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Image(
                    image: AssetImage(Images.coin),
                    width: 24,
                    height: 24,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    recipe.price.toString(),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      decoration: TextDecoration.none,
                    ),
                  ),
                ],
              ),
              SizedBox(
                width: 120,
                child: PrimaryButton(
                  label: 'Unlock',
                  enabled: affordable && !pending,
                  busy: pending,
                  textStyle: const TextStyle(fontSize: 18),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  onPressed: affordable && !pending ? onPurchase : null,
                  uppercase: false,
                ),
              ),
            ],
          ),
        ],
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
