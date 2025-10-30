import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../helpers/image_paths.dart';
import '../providers/player_progress_provider.dart';
import '../providers/storage_providers.dart';
import '../widgets/input.dart';
import '../widgets/primary_button.dart';
import '../widgets/stroke_text.dart';
import '../widgets/snackbar.dart';

import 'home_screen.dart';
import 'login_screen.dart';

class CreateAccountScreen extends ConsumerStatefulWidget {
  const CreateAccountScreen({super.key});

  static const routeName = '/create-account';

  @override
  ConsumerState<CreateAccountScreen> createState() =>
      _CreateAccountScreenState();
}

class _CreateAccountScreenState extends ConsumerState<CreateAccountScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  final _page = PageController(viewportFraction: 0.65);

  int _index = 0;
  bool _isSaving = false;
  bool _hasLoadedInitialName = false;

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

  Future<void> _saveAndContinue() async {
    final isValid = _formKey.currentState?.validate() ?? false;
    if (!isValid) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _isSaving = true;
    });

    final prefs = await ref.read(sharedPreferencesProvider.future);
    final trimmedName = _nameController.text.trim();

    final existing = findProfileByName(prefs, trimmedName);
    if (existing != null) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        buildAppSnackBar(
          'Baker "$trimmedName" already exists. Try logging in.',
          icon: Icons.error_outline_rounded,
          accentColor: const Color(0xFFFF699E),
        ),
      );
      return;
    }

    final profile = ProfileData(
      id: generateProfileId(trimmedName),
      name: trimmedName,
      avatarIndex: _index,
    );

    await saveProfile(prefs, profile);
    ref.invalidate(sharedPreferencesProvider);
    ref.invalidate(playerProgressProvider);

    if (!mounted) return;
    setState(() {
      _isSaving = false;
    });
    Navigator.of(context).pushReplacementNamed(HomeScreen.routeName);
  }

  @override
  Widget build(BuildContext context) {
    final prefsAsync = ref.watch(sharedPreferencesProvider);

    final paddingTop = MediaQuery.paddingOf(context).top + 44;

    return prefsAsync.when(
      data: (prefs) {
        if (!_hasLoadedInitialName) {
          _nameController.clear();
          _hasLoadedInitialName = true;
        }
        return Stack(
          fit: StackFit.expand,
          children: [
            ImageFiltered(
              imageFilter: ImageFilter.blur(sigmaX: 2, sigmaY: 2),
              child: Image.asset(Images.backgroundC, fit: BoxFit.cover),
            ),

            Scaffold(
              backgroundColor: Colors.transparent,
              body: Scaffold(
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
                                text: 'Create Profile',
                                fontSize: 42, 
                              ),
                              const SizedBox(height: 18),
                              StrokeText(
                                text: 'Choose your chef look and name your signature style',
                                fontSize: 16,
                                textAlign: TextAlign.center,
                                strokeWidth: 2,
                                shadowOffset: Offset(0, 2),
                              ),
                              const SizedBox(height: 36),
                              SizedBox(
                                height: 270,
                                child: PageView.builder(
                                  controller: _page,
                                  onPageChanged: (i) =>
                                      setState(() => _index = i),
                                  itemCount: Images.profiles.length,
                                  itemBuilder: (_, i) => _AvatarCard(
                                    asset: Images.profiles[i],
                                    selected: _index == i,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 24),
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
                                      enabled: !_isSaving,
                                      onFieldSubmitted: (_) {
                                        if (!_isSaving) {
                                          _saveAndContinue();
                                        }
                                      },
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
                                      label: 'Start baking',
                                      onPressed: _saveAndContinue,
                                      busy: _isSaving,
                                      enabled: !_isSaving,
                                    ),
                                  ],
                                ),
                              ),
                              const Spacer(),
                              TextButton(
                                onPressed: _isSaving
                                    ? null
                                    : () => Navigator.of(context).pushReplacementNamed(
                                          LoginScreen.routeName,
                                        ),
                                child: Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    RichText(
                                      text: TextSpan(
                                        children: [
                                          TextSpan(
                                            text: 'Already baking here? ',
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
                                            text: 'Log in',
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
                                            text: 'Already baking here? ',
                                            style: TextStyle(
                                              color: Color(0xFF00B8D3),
                                              fontSize: 16,
                                              fontFamily: 'LilitaOne',
                                            ),
                                          ),
                                          TextSpan(
                                            text: 'Log in',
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
            ),
          ],
        );
      },
      loading: () =>
          const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (error, stackTrace) => Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              'Something went wrong while loading your preferences.\n$error',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),
    );
  }
}

class _AvatarCard extends StatelessWidget {
  const _AvatarCard({required this.asset, required this.selected});
  final String asset;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return AnimatedScale(
      scale: selected ? 1.0 : 0.9,
      duration: const Duration(milliseconds: 200),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Container(
          decoration: BoxDecoration(
          gradient: selected ? const RadialGradient(
              colors: [
                Color(0xFFD8D5EA),
                Color(0xFFFF699E),
              ],
              center: Alignment.center,
              radius: 0.95,
              stops: [0.47, 1.0],
            )
          : const RadialGradient(
              colors: [
                Color(0xFFD8D5EA),
                Color(0xFFFFFFFF),
              ],
              center: Alignment.center,
              radius: 0.85,
              stops: [0.47, 1.0],
            ),
          borderRadius: BorderRadius.circular(36),
          border: Border.all(
            color: selected ? const Color(0x88FF699E) : const Color(0x22FF699E),  
            width: 3,
          ),
        ),
        clipBehavior: Clip.antiAlias,
          child: AspectRatio(
            aspectRatio: 1,                         
            child: Image.asset(
              asset,
              fit: BoxFit.cover,
              alignment: Alignment.bottomCenter,   
            ),
          ),
        ),
      ),
    );
  }
}
