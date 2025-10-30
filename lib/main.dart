import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'screens/splash_screen.dart';
import 'screens/create_account_screen.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
import 'screens/spin_screen.dart';
import 'screens/stats_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/recipe_shop_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/preference_quiz_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: SweetBonitaBakeryApp()));
}

class SweetBonitaBakeryApp extends StatelessWidget {
  const SweetBonitaBakeryApp({super.key});

  @override
  Widget build(BuildContext context) {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFFFF699E),
      brightness: Brightness.dark,
    );

    return MaterialApp(
      title: 'Sweet Bonita Bakery',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        fontFamily: 'LilitaOne',
        useMaterial3: true,
        colorScheme: colorScheme,
        scaffoldBackgroundColor: const Color(0xFF1A1222),
        textTheme: const TextTheme(
          displaySmall: TextStyle(fontFamily: 'LilitaOne', letterSpacing: 1.1),
          headlineSmall: TextStyle(fontFamily: 'LilitaOne', letterSpacing: 1.05),
        ),
        appBarTheme: AppBarTheme(
          backgroundColor: colorScheme.surface,
          foregroundColor: colorScheme.onSurface,
          elevation: 0,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: const Color(0x33FFFFFF),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: colorScheme.primary.withAlpha(102)),
          ),
        ),
      ),
      initialRoute: SplashScreen.routeName,
      routes: {
        SplashScreen.routeName: (_) => const SplashScreen(),
        OnboardingScreen.routeName: (_) => const OnboardingScreen(),
        PreferenceQuizScreen.routeName: (_) => const PreferenceQuizScreen(),
        CreateAccountScreen.routeName: (_) => const CreateAccountScreen(),
        LoginScreen.routeName: (_) => const LoginScreen(),
        HomeScreen.routeName: (_) => const HomeScreen(),
        SpinScreen.routeName: (_) => const SpinScreen(),
        StatsScreen.routeName: (_) => const StatsScreen(),
        SettingsScreen.routeName: (_) => const SettingsScreen(),
        ProfileScreen.routeName: (context) => const ProfileScreen(),
        RecipeShopScreen.routeName: (_) => const RecipeShopScreen(),
      },
    );
  }
}
