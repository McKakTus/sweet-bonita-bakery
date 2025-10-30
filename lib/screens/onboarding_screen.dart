import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sweetbonitabakery/widgets/stroke_text.dart';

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
      accentColor: Color(0xFFFF699E),
    ),
    _OnboardingSlide(
      imageAsset: Images.onboardingDisplay,
      title: 'Grow your dessert case',
      description:
          'Unlock Chef Specials, earn coins, and fill your display with signature treats that customers crave.',
      accentColor: Color(0xFFFF699E),
    ),
    _OnboardingSlide(
      imageAsset: Images.onboardingCelebrate,
      title: 'Share sweet moments',
      description:
          'Level up your bakery, celebrate milestones, and keep guests coming back for more sugar-dusted fun.',
      accentColor: Color(0xFFFF699E),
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
          child: Image.asset(Images.backgroundA, fit: BoxFit.cover),
        ),

        Scaffold(
          backgroundColor: Colors.transparent,
          body: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
              child: Column(
                children: [
                  _buildTopBar(context),
                  const SizedBox(height: 32),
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
                    backgroundAsset: _pageIndex == _slides.length - 1
                        ? Images.buttonPink
                        : Images.button,
                    strokeColor: _pageIndex == _slides.length - 1
                      ? const Color(0xFFC92B7F)
                      : const Color(0xFF04909E),
                    uppercase: true,
                    onPressed: _handleContinue,
                  ),
                  const SizedBox(height: 12),
                  TextButton(
                    onPressed: _completeOnboarding,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Text(
                          'Skip for now',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 16,
                            foreground: Paint()
                              ..style = PaintingStyle.stroke
                              ..strokeWidth = 2
                              ..color = const Color(0xFFFFFFFF),
                          ),
                        ),
                        Text(
                          'Skip for now',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Color(0xFFFF699E),
                            fontSize: 16,
                          ),
                        ),
                      ],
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
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: const [
            StrokeText(
              text: 'Sweet Bonita Bakery',
            ),
            SizedBox(height: 6),
            StrokeText(
              text: 'A Cozy World Of Sugar & Sparkle',
              fontSize: 16,
              strokeWidth: 2,
              shadowOffset: Offset(0, 2),
            ),
          ],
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
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(36),
              boxShadow: const [
                BoxShadow(
                  color: Colors.white, 
                  offset: Offset(0, 7),
                  blurRadius: 0, 
                  spreadRadius: 0,
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(36),
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Color(0xFF00B8D3),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(6),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(32),
                    child: Image.asset(
                      slide.imageAsset,
                      fit: BoxFit.fill,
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
          ),
        ),
        const SizedBox(height: 32),
        StrokeText(
          text: slide.title,
          fontSize: 32,
          strokeColor: Color(0xFF00B8D3),
          shadowColor: Color(0xFF00B8D3),
        ),
        const SizedBox(height: 12),
        Stack(
          alignment: Alignment.center,
          children: [
            Text(
             slide.description,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                height: 1.2,
                foreground: Paint()
                  ..style = PaintingStyle.stroke
                  ..strokeWidth = 2
                  ..color = const Color(0xFFFFFFFF),
              ),
            ),
            Text(
              slide.description,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Color(0xFF00B8D3),
                fontSize: 16,
                height: 1.2,
              ),
            ),
          ],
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
              color: isActive ? accent : Color(0xFF00B8D3).withOpacity(0.22),
              borderRadius: BorderRadius.circular(999),
            ),
          );
        },
      ),
    );
  }
}
