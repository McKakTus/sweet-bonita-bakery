import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../helpers/image_paths.dart';
import '../providers/storage_providers.dart';
import '../widgets/primary_button.dart';

import 'create_account_screen.dart';
import 'home_screen.dart';
import 'login_screen.dart';
import 'onboarding_screen.dart';

class PreferenceQuizScreen extends ConsumerStatefulWidget {
  const PreferenceQuizScreen({super.key});

  static const routeName = '/preference-quiz';

  @override
  ConsumerState<PreferenceQuizScreen> createState() => _PreferenceQuizScreenState();
}

class _PreferenceQuizScreenState extends ConsumerState<PreferenceQuizScreen> {
  int _stepIndex = 0;
  final Map<int, Set<String>> _answers = <int, Set<String>>{};

  late final List<_QuizStep> _steps = [
    _QuizStep(
      title: 'Choose your baking vibe',
      subtitle: 'We will queue recipes that match the energy in your kitchen.',
      type: _QuizStepType.single,
      options: const [
        'Cozy Home Baker',
        'Weekend Treat Maker',
        'Showstopper Artist',
      ],
      storageKey: 'baking_vibe',
    ),
    _QuizStep(
      title: 'Any ingredients to avoid?',
      subtitle: 'We will soften the wheel odds for flavors you skip.',
      type: _QuizStepType.multi,
      options: const [
        'Peanuts',
        'Walnuts',
        'Coconut',
        'Citrus',
        'Dark Chocolate',
        'Coffee',
        'Cinnamon',
        'Raisins',
      ],
      storageKey: 'avoid_list',
      optional: true,
    ),
    _QuizStep(
      title: 'Allergy alerts we should know?',
      subtitle: 'We’ll tag recipes with watch-outs before you start mixing.',
      type: _QuizStepType.multi,
      options: const [
        'Gluten',
        'Dairy',
        'Eggs',
        'Tree Nuts',
        'Soy',
        'Sesame',
        'Nightshade',
      ],
      storageKey: 'allergy_flags',
      optional: true,
    ),
    _QuizStep(
      title: 'How much time do you usually have?',
      subtitle: 'We’ll surface bakes that match your schedule.',
      type: _QuizStepType.single,
      options: const [
        'Quick bakes (under 30 mins)',
        'Slow bakes (1 hour of cozy time)',
        'All-out projects (weekend adventures)',
      ],
      storageKey: 'time_budget',
    ),
  ];

  bool get _canContinue {
    final step = _steps[_stepIndex];
    if (step.optional) return true;
    final selection = _answers[_stepIndex];
    return selection != null && selection.isNotEmpty;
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
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildTopBar(context),
                  const SizedBox(height: 22),
                  _ProgressBar(
                    total: _steps.length,
                    index: _stepIndex,
                  ),
                  const SizedBox(height: 32),
                  Expanded(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 320),
                      transitionBuilder: (child, animation) =>
                          FadeTransition(opacity: animation, child: child),
                      child: _buildStepContent(_steps[_stepIndex]),
                    ),
                  ),
                  const SizedBox(height: 24),
                  PrimaryButton(
                    label: _stepIndex == _steps.length - 1
                        ? 'Save my tastes'
                        : 'Continue',
                    uppercase: false,
                    onPressed: _canContinue ? _handleContinue : null,
                    enabled: _canContinue,
                    backgroundGradient: const LinearGradient(
                      colors: [
                        Color(0xFFFFAF28),
                        Color(0xFFFF7A7A),
                      ],
                    ),
                    textStyle: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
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
      children: [
        IconButton(
          style: IconButton.styleFrom(
            backgroundColor: Colors.black.withValues(alpha: 0.35),
          ),
          onPressed: () {
            if (_stepIndex > 0) {
              setState(() => _stepIndex--);
            } else {
              Navigator.of(context).pushReplacementNamed(OnboardingScreen.routeName);
            }
          },
          icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
        ),
        const SizedBox(width: 16),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: const [
            Text(
              'Tell us about your bakery',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.w700,
              ),
            ),
            SizedBox(height: 4),
            Text(
              'We’ll tailor spins and offers.',
              style: TextStyle(color: Colors.white70, fontSize: 14),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStepContent(_QuizStep step) {
    switch (step.type) {
      case _QuizStepType.single:
        return _SingleSelectList(
          step: step,
          selected: _answers[_stepIndex]?.firstOrNull,
          onChanged: (value) {
            setState(() {
              _answers[_stepIndex] = {value};
            });
          },
        );
      case _QuizStepType.multi:
        return _MultiSelectWrap(
          step: step,
          selectedValues: _answers[_stepIndex] ?? <String>{},
          onChanged: (value) {
            setState(() {
              final set = _answers[_stepIndex] ?? <String>{};
              if (set.contains(value)) {
                set.remove(value);
              } else {
                set.add(value);
              }
              _answers[_stepIndex] = set;
            });
          },
        );
    }
  }

  Future<void> _handleContinue() async {
    final bool isLast = _stepIndex == _steps.length - 1;
    if (!isLast) {
      setState(() => _stepIndex++);
      return;
    }
    await _completeSurvey();
  }

  Future<void> _completeSurvey() async {
    final prefs = await ref.read(sharedPreferencesProvider.future);

    for (var i = 0; i < _steps.length; i++) {
      final selections = _answers[i]?.toList(growable: false) ?? const <String>[];
      await prefs.setStringList('survey_${_steps[i].storageKey}', selections);
    }

    await setPreferenceSurveyComplete(prefs);

    final profile = readActiveProfile(prefs);
    String nextRoute;
    if (profile != null) {
      nextRoute = HomeScreen.routeName;
    } else {
      final profiles = readAllProfiles(prefs);
      nextRoute = profiles.isNotEmpty
          ? LoginScreen.routeName
          : CreateAccountScreen.routeName;
    }

    if (!mounted) return;
    Navigator.of(context).pushReplacementNamed(nextRoute);
  }
}

class _ProgressBar extends StatelessWidget {
  const _ProgressBar({
    required this.total,
    required this.index,
  });

  final int total;
  final int index;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: List.generate(
        total,
        (i) {
          final bool isActive = i <= index;
          return Expanded(
            child: Container(
              height: 6,
              margin: EdgeInsets.only(right: i == total - 1 ? 0 : 8),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                color: isActive ? const Color(0xFFFFAF28) : Colors.white24,
              ),
            ),
          );
        },
      ),
    );
  }
}

class _SingleSelectList extends StatelessWidget {
  const _SingleSelectList({
    required this.step,
    required this.selected,
    required this.onChanged,
  });

  final _QuizStep step;
  final String? selected;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          step.title,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 24,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          step.subtitle ?? '',
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 15,
          ),
        ),
        const SizedBox(height: 24),
        ...step.options.map(
          (option) {
            final bool isSelected = option == selected;
            return Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: _SelectableCard(
                label: option,
                selected: isSelected,
                onTap: () => onChanged(option),
              ),
            );
          },
        ),
      ],
    );
  }
}

class _MultiSelectWrap extends StatelessWidget {
  const _MultiSelectWrap({
    required this.step,
    required this.selectedValues,
    required this.onChanged,
  });

  final _QuizStep step;
  final Set<String> selectedValues;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          step.title,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 24,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          step.subtitle ?? '',
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 15,
          ),
        ),
        const SizedBox(height: 24),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: step.options
              .map(
                (option) => _SelectableChip(
                  label: option,
                  selected: selectedValues.contains(option),
                  onTap: () => onChanged(option),
                ),
              )
              .toList(growable: false),
        ),
        if (step.optional) ...[
          const SizedBox(height: 18),
          const Text(
            'Optional — leave blank if everything is welcome.',
            style: TextStyle(color: Colors.white38, fontSize: 13),
          ),
        ],
      ],
    );
  }
}

class _SelectableCard extends StatelessWidget {
  const _SelectableCard({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          color: selected ? const Color(0xFFFFAF28).withOpacity(0.18) : Colors.white12,
          border: Border.all(
            color: selected ? const Color(0xFFFFAF28) : Colors.white24,
            width: 2,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: const Color(0xFFFFAF28).withOpacity(0.4),
                    blurRadius: 18,
                    offset: const Offset(0, 10),
                  ),
                ]
              : const [],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ),
            AnimatedScale(
              duration: const Duration(milliseconds: 200),
              scale: selected ? 1.0 : 0.0,
              child: const Icon(
                Icons.check_circle_rounded,
                color: Color(0xFFFFAF28),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SelectableChip extends StatelessWidget {
  const _SelectableChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFFF7A7A).withOpacity(0.2) : Colors.white12,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? const Color(0xFFFF7A7A) : Colors.white24,
            width: 1.8,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: Colors.white,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            fontSize: 15,
          ),
        ),
      ),
    );
  }
}

class _QuizStep {
  const _QuizStep({
    required this.title,
    required this.type,
    required this.options,
    required this.storageKey,
    this.subtitle,
    this.optional = false,
  });

  final String title;
  final String? subtitle;
  final _QuizStepType type;
  final List<String> options;
  final String storageKey;
  final bool optional;
}

enum _QuizStepType { single, multi }

extension on Set<String> {
  String? get firstOrNull => isEmpty ? null : first;
}
