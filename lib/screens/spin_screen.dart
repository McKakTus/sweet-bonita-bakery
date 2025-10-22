import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../helpers/image_paths.dart';
import '../models/player_progress.dart';
import '../models/recipe.dart';
import '../providers/player_progress_provider.dart';
import '../providers/recipe_providers.dart';
import '../providers/storage_providers.dart';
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

  List<Recipe> _wheelRecipes = const [];
  String? _recipePoolSignature;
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
    final profileAsync = ref.watch(activeProfileProvider);
    final progressAsync = ref.watch(playerProgressProvider);
    final recipesAsync = ref.watch(unlockedRecipesProvider);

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
                _redirectToAuth();
                return const Center(child: CircularProgressIndicator());
              }

              return recipesAsync.when(
                data: (recipes) => progressAsync.when(
                  data: (progress) {
                    _ensureWheelRecipes(progress, recipes);
                    return _buildContent(
                      context,
                      profile,
                      progress,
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
    List<Recipe> recipes,
  ) {
    final availableRecipes = recipes
        .where((recipe) => !progress.cookedRecipeIds.contains(recipe.id))
        .toList(growable: false);
    final bool hasSegments = _wheelRecipes.length == 8;
    final bool hasRecipes = availableRecipes.isNotEmpty;
    final bool canSpin = !_isSpinning && hasSegments && hasRecipes;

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
                              segmentAssets: _wheelRecipes
                                  .map((recipe) => recipe.imageAsset)
                                  .toList(growable: false),
                              enabled: canSpin,
                              onSpinPressed: () => _onWheelTapped(
                                hasSegments: hasSegments,
                                hasRecipes: hasRecipes,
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
                    'Cooked everything! Unlock or purchase more recipes to spin again.',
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

  void _ensureWheelRecipes(PlayerProgress progress, List<Recipe> recipes) {
    final available = recipes
        .where((recipe) => !progress.cookedRecipeIds.contains(recipe.id))
        .toList(growable: false);
    final ids = available.map((recipe) => recipe.id).toList()..sort();
    final signature = ids.join('|');
    if (_recipePoolSignature == signature && _wheelRecipes.length == 8) {
      return;
    }
    _recipePoolSignature = signature;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() {
        _wheelRecipes = _selectWheelRecipes(available);
      });
    });
  }

  void _onWheelTapped({required bool hasSegments, required bool hasRecipes}) {
    if (_isSpinning || !hasSegments) return;
    if (!hasRecipes) {
      _showSnack(
        'No uncooked recipes available. Unlock more in the shop.',
        icon: Icons.storefront_outlined,
        accentColor: const Color(0xFF6DD3FF),
      );
      return;
    }
    _handleSpinPressed();
  }

  Future<void> _handleSpinPressed() async {
    if (_wheelRecipes.isEmpty || _isSpinning) {
      return;
    }

    final int segmentCount = _wheelRecipes.length;
    final int targetIndex = _random.nextInt(segmentCount);
    await ref.read(playerProgressProvider.notifier).setCurrentBet(0);
    final Recipe selectedRecipe = _wheelRecipes[targetIndex];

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

  List<Recipe> _selectWheelRecipes(List<Recipe> available) {
    if (available.isEmpty) return const <Recipe>[];

    final pool = List<Recipe>.from(available)..shuffle(_random);
    if (pool.length >= 8) {
      return pool.take(8).toList(growable: false);
    }

    final result = <Recipe>[];
    while (result.length < 8) {
      result.add(pool[result.length % pool.length]);
    }
    return result;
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
