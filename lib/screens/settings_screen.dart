import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../helpers/image_paths.dart';
import '../helpers/link.dart';

import '../widgets/header.dart';
import '../widgets/stroke_text.dart';
import '../widgets/primary_button.dart';
import '../widgets/bottom_navbar.dart';

import '../providers/player_progress_provider.dart';
import '../providers/storage_providers.dart';

import 'profile_screen.dart';
import 'web_screen.dart';
import 'login_screen.dart';
import 'home_screen.dart';
import 'spin_screen.dart';
import 'stats_screen.dart';
import 'recipe_shop_screen.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  static const routeName = '/settings';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(activeProfileProvider);
    final progressAsync = ref.watch(playerProgressProvider);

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
              current: NavItem.settings,
              onTap: (item) => _handleNavTap(context, item),
            ),
          ),
          body: progressAsync.when(
            data: (progress) => profileAsync.when(
              data: (profile) {
                if (profile == null) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (!context.mounted) return;
                    Navigator.of(
                      context,
                    ).pushReplacementNamed(LoginScreen.routeName);
                  });
                  return const Center(child: CircularProgressIndicator());
                }

                return Column(
                  children: [
                    ProfileHeader(
                      userName: profile.name,
                      avatarIndex: profile.avatarIndex,
                      progress: progress,
                      onStatsTap: () => Navigator.of(context).pop(),
                    ),
                    Expanded(
                      child: Column(
                        children: [
                          const SizedBox(height: 46),
                          const StrokeText(
                            text: 'Settings',
                            fontSize: 46,
                          ),
                          const SizedBox(height: 16),
                          const StrokeText(
                            text: 'Tune your profile, adjust your preferences,\n and review the fine print',
                            textAlign: TextAlign.center,
                            fontSize: 16,
                            height: 1.4,
                            strokeWidth: 2,
                            shadowOffset: Offset(0, 2),
                          ),
                          const SizedBox(height: 36),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 44),
                            child: Column(
                              children: [
                                MenuButton(
                                  text: 'View Profile',
                                  onPressed: () => Navigator.of(
                                    context,
                                  ).pushNamed(ProfileScreen.routeName),
                                ),
                                const SizedBox(height: 20),
                                MenuButton(
                                  text: 'Privacy Policy',
                                  onPressed: () => Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => WebScreen(
                                        title: 'Privacy Policy',
                                        link: AppLinks.privacyPolicy,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 20),
                                MenuButton(
                                  text: 'Terms & Conditions',
                                  onPressed: () => Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => WebScreen(
                                        title: 'Terms & Conditions',
                                        link: AppLinks.terms,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => _ErrorState(message: e.toString()),
            ),
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => _ErrorState(message: e.toString()),
          ),
        ),
      ],
    );
  }
}

void _handleNavTap(BuildContext context, NavItem item) {
  if (item == NavItem.settings) return;
  switch (item) {
    case NavItem.home:
      Navigator.of(context).pushNamed(HomeScreen.routeName);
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
      break;
  }
}

class MenuButton extends StatelessWidget {
  final String text;
  final VoidCallback onPressed;

  const MenuButton({super.key, required this.text, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return PrimaryButton(
      label: text,
      onPressed: onPressed,
      uppercase: true,
      fontSize: 24,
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
              style: const TextStyle(color: Colors.white70),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
