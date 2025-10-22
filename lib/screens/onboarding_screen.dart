import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../helpers/image_paths.dart';
import '../providers/storage_providers.dart';
import '../widgets/primary_button.dart';

import 'preference_quiz_screen.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  static const routeName = '/onboarding';

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  late final PageController _pageController;
  int _pageIndex = 0;

  final List<_OnboardingSlide> _slides = const [
    _OnboardingSlide(
      imageAsset: Images.onboardingSpin,
      title: 'Spin up a star recipe',
      description:
          'Let the bakery wheel choose your next show-stopping bake. Each spin reveals a fresh challenge and tasty rewards.',
      accentColor: Color(0xFFFFAF28),
    ),
    _OnboardingSlide(
      imageAsset: Images.onboardingDisplay,
      title: 'Grow your dessert case',
      description:
          'Unlock Chef Specials, earn coins, and fill your display with signature treats that customers crave.',
      accentColor: Color(0xFF6DD3FF),
    ),
    _OnboardingSlide(
      imageAsset: Images.onboardingCelebrate,
      title: 'Share sweet moments',
      description:
          'Level up your bakery, celebrate milestones, and keep guests coming back for more sugar-dusted fun.',
      accentColor: Color(0xFF00F5A0),
    ),
  ];

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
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
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
              child: Column(
                children: [
                  _buildTopBar(context),
                  const SizedBox(height: 24),
                  Expanded(
                    child: PageView.builder(
                      controller: _pageController,
                      onPageChanged: (index) =>
                          setState(() => _pageIndex = index),
                      itemCount: _slides.length,
                      itemBuilder: (context, index) =>
                          _OnboardingSlideView(slide: _slides[index]),
                    ),
                  ),
                  const SizedBox(height: 24),
                  _SlideIndicator(
                    length: _slides.length,
                    index: _pageIndex,
                    accent: _slides[_pageIndex].accentColor,
                  ),
                  const SizedBox(height: 24),
                  PrimaryButton(
                    label: _pageIndex == _slides.length - 1
                        ? 'Let’s bake'
                        : 'Continue',
                    uppercase: false,
                    onPressed: _handleContinue,
                    backgroundGradient: LinearGradient(
                      colors: [
                        _slides[_pageIndex].accentColor.withOpacity(0.85),
                        const Color(0xFFFF8A65),
                      ],
                    ),
                    textStyle: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextButton(
                    onPressed: _completeOnboarding,
                    child: const Text(
                      'Skip for now',
                      style: TextStyle(color: Colors.white70, fontSize: 15),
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

  Widget _buildTopBar(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.35),
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Icon(
                Icons.cake_rounded,
                color: Colors.white,
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                Text(
                  'Sweet Bonita Bakery',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'A cozy world of sugar & sparkle',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ],
        ),
        Text(
          '${_pageIndex + 1}/${_slides.length}',
          style: const TextStyle(
            color: Colors.white60,
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Future<void> _handleContinue() async {
    final bool isLast = _pageIndex == _slides.length - 1;
    if (!isLast) {
      await _pageController.animateToPage(
        _pageIndex + 1,
        curve: Curves.easeInOut,
        duration: const Duration(milliseconds: 420),
      );
      return;
    }
    await _completeOnboarding();
  }

  Future<void> _completeOnboarding() async {
    final prefs = await ref.read(sharedPreferencesProvider.future);
    await setOnboardingComplete(prefs);
    if (!mounted) return;
    Navigator.of(context).pushReplacementNamed(PreferenceQuizScreen.routeName);
  }
}

class _OnboardingSlide {
  const _OnboardingSlide({
    required this.imageAsset,
    required this.title,
    required this.description,
    required this.accentColor,
  });

  final String imageAsset;
  final String title;
  final String description;
  final Color accentColor;
}

class _OnboardingSlideView extends StatelessWidget {
  const _OnboardingSlideView({required this.slide});

  final _OnboardingSlide slide;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(28),
            child: Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: slide.accentColor.withOpacity(0.12),
              ),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Image.asset(
                  slide.imageAsset,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) {
                    return _SlidePlaceholder(
                      accent: slide.accentColor,
                      assetPath: slide.imageAsset,
                    );
                  },
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 32),
        Text(
          slide.title,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 26,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          slide.description,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 15,
            height: 1.4,
          ),
        ),
      ],
    );
  }
}

class _SlidePlaceholder extends StatelessWidget {
  const _SlidePlaceholder({
    required this.accent,
    required this.assetPath,
  });

  final Color accent;
  final String assetPath;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.image_outlined, color: accent, size: 64),
          const SizedBox(height: 12),
          Text(
            'Provide an illustration at:\n$assetPath',
            textAlign: TextAlign.center,
            style: TextStyle(color: accent, fontSize: 14),
          ),
        ],
      ),
    );
  }
}

class _SlideIndicator extends StatelessWidget {
  const _SlideIndicator({
    required this.length,
    required this.index,
    required this.accent,
  });

  final int length;
  final int index;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(
        length,
        (i) {
          final bool isActive = i == index;
          return AnimatedContainer(
            duration: const Duration(milliseconds: 240),
            width: isActive ? 28 : 10,
            height: 10,
            margin: const EdgeInsets.symmetric(horizontal: 5),
            decoration: BoxDecoration(
              color: isActive ? accent : Colors.white24,
              borderRadius: BorderRadius.circular(999),
            ),
          );
        },
      ),
    );
  }
}
