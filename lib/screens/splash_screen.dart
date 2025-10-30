import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sweetbonitabakery/widgets/outlined_text.dart';

import '../helpers/image_paths.dart';
import '../widgets/slide_to_start_button.dart';
import '../widgets/outlined_text.dart';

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
                    padding: const EdgeInsets.fromLTRB(32, 0, 32, 40),
                    child: _hasActiveProfile
                        ? Center(
                            child: _ReturningLoader(
                              onCompleted: _goNext,
                            ),
                          )
                        : SlideToStartButton(
                            label: 'Get Started',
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
  const _ReturningLoader({required this.onCompleted});

  final Future<void> Function() onCompleted;

  @override
  State<_ReturningLoader> createState() => _ReturningLoaderState();
}

class _ReturningLoaderState extends State<_ReturningLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _progress;
  bool _hasReportedCompletion = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );
    _progress = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOutCubic,
    );
    _controller.addStatusListener(_handleStatus);
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.removeStatusListener(_handleStatus);
    _controller.dispose();
    super.dispose();
  }

  void _handleStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed && !_hasReportedCompletion) {
      _hasReportedCompletion = true;
      widget.onCompleted();
    }
  }

  @override
  Widget build(BuildContext context) {
    final Color accent = const Color(0xFFF345A9);
    final Color track = Colors.white.withOpacity(0.35);
    final double barHeight = 14;
    final double borderRadius = barHeight * 0.75;

    return SizedBox(
      width: 240,
      child: AnimatedBuilder(
        animation: _progress,
        builder: (context, _) {
          final double value = _progress.value;
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(borderRadius),
                child: Stack(
                  children: [
                    Container(
                      height: barHeight,
                      decoration: BoxDecoration(
                        color: track,
                        borderRadius: BorderRadius.circular(borderRadius),
                      ),
                    ),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: FractionallySizedBox(
                        widthFactor: value.clamp(0.0, 1.0),
                        child: Container(
                          height: barHeight,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                accent,
                                accent.withOpacity(0.85),
                              ],
                            ),
                            borderRadius:
                                BorderRadius.circular(borderRadius),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              OutlinedText(
                text: '${(value * 100).round()}%',

              ),
            ],
          );
        },
      ),
    );
  }
}
