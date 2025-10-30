import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../helpers/image_paths.dart';
import '../providers/player_progress_provider.dart';
import '../providers/storage_providers.dart';
import '../widgets/input.dart';
import '../widgets/snackbar.dart';
import '../widgets/primary_button.dart';
import '../widgets/stroke_text.dart';

import 'create_account_screen.dart';
import 'home_screen.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  static const routeName = '/login';

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    final isValid = _formKey.currentState?.validate() ?? false;
    if (!isValid) return;

    FocusScope.of(context).unfocus();
    setState(() => _isLoading = true);

    final prefs = await ref.read(sharedPreferencesProvider.future);
    final name = _nameController.text.trim();
    final profile = findProfileByName(prefs, name);

    if (profile == null) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        buildAppSnackBar(
          'No baker found for "$name".',
          icon: Icons.error_outline_rounded,
          accentColor: const Color(0xFFFF699E),
        ),
      );
      return;
    }

    await setActiveProfile(prefs, profile.id);
    ref.invalidate(sharedPreferencesProvider);
    ref.invalidate(playerProgressProvider);

    if (!mounted) return;
    setState(() => _isLoading = false);
    Navigator.of(context).pushReplacementNamed(HomeScreen.routeName);
  }

  @override
  Widget build(BuildContext context) {
    final paddingTop = MediaQuery.paddingOf(context).top + 44;

    return Stack(
      fit: StackFit.expand,
      children: [
        ImageFiltered(
          imageFilter: ImageFilter.blur(sigmaX: 2, sigmaY: 2),
          child: Image.asset(Images.backgroundC, fit: BoxFit.cover),
        ),

        Scaffold(
          backgroundColor: Colors.transparent,
          body: SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: MediaQuery.of(context).size.height,
              ),
              child: IntrinsicHeight(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(0, paddingTop, 0, 24),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      children: [
                        const StrokeText(
                          text: 'Login',
                          fontSize: 42,
                        ),
                        const SizedBox(height: 12),
                        StrokeText(
                          text: 'Enter the baker name you used when setting\n up your kitchen',
                          textAlign: TextAlign.center,
                          height: 1.4,
                          fontSize: 16,
                          strokeWidth: 2,
                          shadowOffset: Offset(0, 2),
                        ),
                        const SizedBox(height: 32),
                        Container(
                          margin: const EdgeInsets.symmetric(
                            horizontal: 40,
                          ),
                          child: Column(
                            crossAxisAlignment:
                                CrossAxisAlignment.stretch,
                            children: [
                              Input(
                                controller: _nameController,
                                labelText: 'Name',
                                hintText: 'e.g. Sweet Bonita',
                                textCapitalization:
                                    TextCapitalization.words,
                                textInputAction: TextInputAction.done,
                                validator: (value) {
                                  if (value == null ||
                                      value.trim().isEmpty) {
                                    return 'Please enter your name to continue';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 24),
                              PrimaryButton(
                                label: 'Enter bakery',
                                onPressed: _login,
                                busy: _isLoading,
                                enabled: !_isLoading,
                              ),
                            ],
                          ),
                        ),
                        const Spacer(),
                        TextButton(
                          onPressed: _isLoading
                              ? null
                              : () =>
                                  Navigator.of(context).pushReplacementNamed(
                                    CreateAccountScreen.routeName,
                                  ),
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              RichText(
                                text: TextSpan(
                                  children: [
                                    TextSpan(
                                      text: 'Need a new baker profile? ',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontFamily: 'LilitaOne',
                                        foreground: Paint()
                                          ..style = PaintingStyle.stroke
                                          ..strokeWidth = 2
                                          ..color = const Color(0xFFFFFFFF),
                                      ),
                                    ),
                                    TextSpan(
                                      text: 'Create one',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontFamily: 'LilitaOne',
                                        foreground: Paint()
                                          ..style = PaintingStyle.stroke
                                          ..strokeWidth = 2
                                          ..color = const Color(0xFFFFFFFF),
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              RichText(
                                text: const TextSpan(
                                  children: [
                                    TextSpan(
                                      text: 'Need a new baker profile? ',
                                      style: TextStyle(
                                        color: Color(0xFF00B8D3),
                                        fontSize: 16,
                                        fontFamily: 'LilitaOne',
                                      ),
                                    ),
                                    TextSpan(
                                      text: 'Create one',
                                      style: TextStyle(
                                        color: Color(0xFFFF699E),
                                        fontSize: 16,
                                        fontFamily: 'LilitaOne',
                                      ),
                                    ),
                                  ],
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
            ),
          ),
        ),
      ],
    );
  }
}
