import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../helpers/image_paths.dart';
import '../models/player_progress.dart';
import '../models/recipe.dart';
import '../models/wheel_segment.dart';
import '../providers/player_progress_provider.dart';
import '../providers/recipe_providers.dart';
import '../providers/storage_providers.dart';
import '../providers/wheel_config_provider.dart';
import '../widgets/snackbar.dart';
import '../widgets/header.dart';
import '../widgets/stroke_text.dart';
import '../widgets/wheel_display.dart';

import 'create_account_screen.dart';
import 'login_screen.dart';
import 'recipe_screen.dart';
import 'stats_screen.dart';

class SpinScreen extends ConsumerStatefulWidget {
  const SpinScreen({super.key});

  static const routeName = '/spin';

  @override
  ConsumerState<SpinScreen> createState() => _SpinScreenState();
}

class _SpinScreenState extends ConsumerState<SpinScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  Animation<double>? _rotationAnimation;
  double _currentRotation = 0;
  final math.Random _random = math.Random();

  List<WheelSegmentConfig> _wheelSegments = const [];
  String? _segmentSignature;
  bool _isSpinning = false;
  Recipe? _pendingRecipe;

  @override
  void initState() {
    super.initState();
    _controller =
        AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 5000),
        )..addStatusListener((status) {
          if (status == AnimationStatus.completed) {
            _handleSpinCompleted();
          }
        });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final wheelConfig = ref.watch(wheelConfigProvider);
    final profileAsync = ref.watch(activeProfileProvider);
    final progressAsync = ref.watch(playerProgressProvider);
    final recipesAsync = ref.watch(unlockedRecipesProvider);

    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(Images.background, fit: BoxFit.cover),
        BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 3, sigmaY: 3),
          child: Container(color: Colors.black.withValues(alpha: 0.2)),
        ),
        Scaffold(
          backgroundColor: Colors.transparent,
          body: profileAsync.when(
            data: (profile) {
              if (profile == null) {
                _redirectToAuth();
                return const Center(child: CircularProgressIndicator());
              }

              return recipesAsync.when(
                data: (recipes) => progressAsync.when(
                  data: (progress) {
                    _ensureWheelSegments(wheelConfig);
                    return _buildContent(
                      context,
                      profile,
                      progress,
                      wheelConfig,
                      recipes,
                    );
                  },
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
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
    WheelConfig config,
    List<Recipe> recipes,
  ) {
    _ensureValidBet(progress, config);
    final int bet = 0;
    final bool hasSegments = _wheelSegments.isNotEmpty;
    final bool hasChips = progress.chips >= bet;
    final bool hasRecipes = recipes.isNotEmpty;
    final bool canSpin = !_isSpinning && hasSegments && hasChips && hasRecipes;

    return Column(
      children: [
        ProfileHeader(
          userName: profile.name,
          avatarIndex: profile.avatarIndex,
          progress: progress,
          onStatsTap: () =>
              Navigator.of(context).pushNamed(StatsScreen.routeName),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              children: [
                const SizedBox(height: 44),
                const StrokeText(
                  text: 'SPIN FOR A RECIPE',
                  fontSize: 36,
                  strokeColor: Color(0xFFD8D5EA),
                  fillColor: Colors.white,
                  shadowColor: Color(0xFF46557B),
                  shadowBlurRadius: 4,
                  shadowOffset: Offset(0, 3),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Discover your next bake! Spin to\n reveal a featured recipe',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white70, fontSize: 16),
                ),
                const SizedBox(height: 24),
                Expanded(
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: hasSegments
                        ? _WheelDock(
                            child: WheelDisplay(
                              controller: _controller,
                              rotationAnimation: _rotationAnimation,
                              currentRotation: _currentRotation,
                              labels: _wheelSegments
                                  .map(
                                    (segment) =>
                                        segment.displayName.toUpperCase(),
                                  )
                                  .toList(growable: false),
                              enabled: canSpin,
                              onSpinPressed: () => _onWheelTapped(
                                progress,
                                config,
                                recipes,
                                hasSegments,
                                hasChips,
                                hasRecipes,
                              ),
                            ),
                          )
                        : const SizedBox(
                            width: 48,
                            height: 48,
                            child: CircularProgressIndicator(),
                          ),
                  ),
                ),
                const SizedBox(height: 24),
                if (!hasRecipes)
                  const Text(
                    'Add more recipes in the shop to keep spinning.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white60),
                  ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ],
    );
  }

  void _ensureWheelSegments(WheelConfig config) {
    final signature = config.segments
        .map((segment) => '${segment.id.name}:${segment.displayName}')
        .join('|');
    if (_segmentSignature == signature) {
      return;
    }
    _segmentSignature = signature;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() {
        _wheelSegments = _expandSegments(config.segments);
      });
    });
  }

  void _ensureValidBet(PlayerProgress progress, WheelConfig config) {
    if (progress.currentBet == 0) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(playerProgressProvider.notifier).setCurrentBet(0);
    });
  }

  void _onWheelTapped(
    PlayerProgress progress,
    WheelConfig config,
    List<Recipe> recipes,
    bool hasSegments,
    bool hasChips,
    bool hasRecipes,
  ) {
    if (_isSpinning || !hasSegments) return;
    if (!hasRecipes) {
      _showSnack(
        'No recipes available. Unlock more in the shop.',
        icon: Icons.storefront_outlined,
        accentColor: const Color(0xFF6DD3FF),
      );
      return;
    }
    _handleSpinPressed(progress, config, recipes);
  }

  Future<void> _handleSpinPressed(
    PlayerProgress progress,
    WheelConfig config,
    List<Recipe> recipes,
  ) async {
    if (_wheelSegments.isEmpty || _isSpinning) {
      return;
    }

    final cooked = progress.cookedRecipeIds;
    final int segmentCount = _wheelSegments.length;
    final int targetIndex = _random.nextInt(segmentCount);
    final WheelSegmentConfig segment = _wheelSegments[targetIndex];
    const int bet = 0;
    await ref.read(playerProgressProvider.notifier).setCurrentBet(bet);

    final Recipe? selectedRecipe = _selectRecipeForSegment(
      segment,
      recipes,
      cooked,
    );
    if (selectedRecipe == null) {
      _showSnack(
        'Could not find a recipe for this segment.',
        icon: Icons.search_off_outlined,
        accentColor: const Color(0xFFFFAF28),
      );
      return;
    }

    final double segmentAngle = (2 * math.pi) / segmentCount;
    final double currentNorm = _normalizeAngle(_currentRotation);
    final double targetNorm = _normalizeAngle(-targetIndex * segmentAngle);

    double delta = targetNorm - currentNorm;
    if (delta <= 0) {
      delta += 2 * math.pi;
    }

    final int spins = 4 + _random.nextInt(3);
    final double finalRotation = _currentRotation + delta + spins * 2 * math.pi;

    _rotationAnimation = Tween<double>(
      begin: _currentRotation,
      end: finalRotation,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutQuart));

    setState(() {
      _isSpinning = true;
      _pendingRecipe = selectedRecipe;
    });

    _controller
      ..reset()
      ..forward();
  }

  void _handleSpinCompleted() {
    if (!mounted) return;
    setState(() {
      if (_rotationAnimation != null) {
        _currentRotation = _normalizeAngle(_rotationAnimation!.value);
      }
      _rotationAnimation = null;
      _isSpinning = false;
    });

    final recipe = _pendingRecipe;
    _pendingRecipe = null;

    if (recipe == null) {
      _showSnack(
        'Something went wrong. Please try again.',
        icon: Icons.error_outline_rounded,
        accentColor: const Color(0xFFFF6E6E),
      );
      return;
    }

    _openRecipe(recipe);
  }

  Future<void> _openRecipe(Recipe recipe) async {
    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => RecipeScreen(recipe: recipe)),
    );

    if (result == true) {
      ref.invalidate(playerProgressProvider);
    }
  }

  Recipe? _selectRecipeForSegment(
    WheelSegmentConfig segment,
    List<Recipe> recipes,
    Set<String> cooked,
  ) {
    if (recipes.isEmpty) return null;

    RecipeDifficulty? targetDifficulty;
    final difficultyLabel = segment.baseDifficulty.trim().toLowerCase();
    for (final difficulty in RecipeDifficulty.values) {
      if (difficulty.name == difficultyLabel) {
        targetDifficulty = difficulty;
        break;
      }
    }

    List<Recipe> candidates = recipes;
    if (targetDifficulty != null) {
      final filtered = recipes
          .where((recipe) => recipe.difficulty == targetDifficulty!)
          .toList();
      if (filtered.isNotEmpty) {
        candidates = filtered;
      }
    }

    final freshCandidates = candidates
        .where((recipe) => !cooked.contains(recipe.id))
        .toList(growable: false);
    if (freshCandidates.isEmpty) {
      return null;
    }
    return freshCandidates[_random.nextInt(freshCandidates.length)];
  }

  void _redirectToAuth() {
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

  void _showSnack(
    String message, {
    IconData icon = Icons.info_outline_rounded,
    Color accentColor = const Color(0xFFFFAF28),
  }) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      buildAppSnackBar(message, icon: icon, accentColor: accentColor),
    );
  }

  List<WheelSegmentConfig> _expandSegments(List<WheelSegmentConfig> segments) {
    final expanded = <WheelSegmentConfig>[];
    for (final segment in segments) {
      final count = math.max(1, math.min(segment.weight ?? 1, 4));
      for (var i = 0; i < count; i++) {
        expanded.add(segment);
      }
    }
    return expanded.isEmpty ? segments : expanded;
  }

  double _normalizeAngle(double angle) {
    final twoPi = 2 * math.pi;
    final normalized = angle % twoPi;
    return normalized < 0 ? normalized + twoPi : normalized;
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
              style: const TextStyle(color: Colors.white70),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _WheelDock extends StatelessWidget {
  const _WheelDock({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width + 180;
    final wheelSize = screenWidth;
    final visibleHeight = wheelSize * 0.85;

    return SizedBox(
      width: double.infinity,
      height: visibleHeight,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.topCenter,
        children: [
          Positioned(
            top: 140,
            child: SizedBox(width: wheelSize, height: wheelSize, child: child),
          ),
        ],
      ),
    );
  }
}
