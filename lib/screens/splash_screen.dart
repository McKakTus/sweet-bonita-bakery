import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../helpers/image_paths.dart';
import '../widgets/slide_to_start_button.dart';

import '../providers/storage_providers.dart';

import 'create_account_screen.dart';
import 'home_screen.dart';
import 'login_screen.dart';
import 'onboarding_screen.dart';
import 'preference_quiz_screen.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  static const routeName = '/';

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  bool _isResolving = true;
  String? _targetRoute;
  bool _hasActiveProfile = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _resolveNextRoute();
    });
  }

  Future<void> _resolveNextRoute() async {
    final prefs = await ref.read(sharedPreferencesProvider.future);
    if (!mounted) return;

    final profiles = readAllProfiles(prefs);
    final bool hasProfiles = profiles.isNotEmpty;
    final profile = readActiveProfile(prefs);

    final bool hasCompletedOnboarding =
        hasProfiles && isOnboardingComplete(prefs);
    final bool hasCompletedSurvey =
        hasProfiles && isPreferenceSurveyComplete(prefs);

    String next;
    bool hasActiveProfile = false;
    if (!hasCompletedOnboarding) {
      next = OnboardingScreen.routeName;
    } else if (!hasCompletedSurvey) {
      next = PreferenceQuizScreen.routeName;
    } else {
      if (profile != null) {
        next = HomeScreen.routeName;
        hasActiveProfile = true;
      } else {
        next = hasProfiles ? LoginScreen.routeName : CreateAccountScreen.routeName;
      }
    }

    setState(() {
      _targetRoute = next;
      _isResolving = false;
      _hasActiveProfile = hasActiveProfile;
    });

    if (hasActiveProfile) {
      await Future<void>.delayed(const Duration(milliseconds: 900));
      if (!mounted) return;
      await _goNext();
    }
  }

  Future<void> _goNext() async {
    final route = _targetRoute;
    if (route == null || !mounted) return;
    final prefs = await ref.read(sharedPreferencesProvider.future);
    await setFirstLaunchComplete(prefs);
    if (!mounted) return;
    Navigator.of(context).pushReplacementNamed(route);
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        ImageFiltered(
          imageFilter: ImageFilter.blur(sigmaX: 2, sigmaY: 2),
          child: Image.asset(Images.backgroundD, fit: BoxFit.cover),
        ),

        Scaffold(
          backgroundColor: Colors.transparent,
          body: SafeArea(
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const SizedBox(),
                  Image(image: AssetImage(Images.logo), width: 260),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 0, 24, 40),
                    child: _hasActiveProfile
                        ? const Center(child: _ReturningLoader())
                        : SlideToStartButton(
                            label: _targetRoute == OnboardingScreen.routeName
                                ? 'Slide to tour the bakery'
                                : 'Slide to reopen the ovens',
                            onCompleted: () {
                              _goNext();
                            },
                            enabled: !_isResolving && _targetRoute != null,
                            loading: _isResolving,
                          ),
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

class _ReturningLoader extends StatefulWidget {
  const _ReturningLoader();

  @override
  State<_ReturningLoader> createState() => _ReturningLoaderState();
}

class _ReturningLoaderState extends State<_ReturningLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final Color active = colorScheme.primary;
    final Color inactive = active.withOpacity(0.25);
    const int dotCount = 10;
    const double size = 62;
    const double radius = size * 0.34;
    const double dotSize = size * 0.14;

    return SizedBox(
      width: size,
      height: size,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          return Stack(
            alignment: Alignment.center,
            children: List.generate(dotCount, (index) {
              final double angle = (index / dotCount) * 2 * math.pi;
              final double phase = (_controller.value + index / dotCount) % 1.0;
              final double intensity =
                  1 - (2 * (phase - 0.5).abs()).clamp(0.0, 1.0);
              final double scale = 0.66 + (0.34 * intensity);
              final Color color =
                  Color.lerp(inactive, active, intensity) ??
                  active.withOpacity(0.6);

              return Transform.translate(
                offset: Offset(
                  radius * math.cos(angle),
                  radius * math.sin(angle),
                ),
                child: Transform.scale(
                  scale: scale,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                    ),
                    child: SizedBox.square(dimension: dotSize),
                  ),
                ),
              );
            }),
          );
        },
      ),
    );
  }
}
