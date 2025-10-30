import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../helpers/image_paths.dart';
import '../providers/storage_providers.dart';
import '../providers/player_progress_provider.dart';
import '../widgets/input.dart';
import '../widgets/primary_button.dart';
import '../widgets/stroke_text.dart';
import '../widgets/snackbar.dart';
import '../widgets/outlined_text.dart';

import 'create_account_screen.dart';
import 'login_screen.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  static const routeName = '/profile';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return const _ProfileScreenBody();
  }
}

class _ProfileScreenBody extends ConsumerStatefulWidget {
  const _ProfileScreenBody();

  @override
  ConsumerState<_ProfileScreenBody> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<_ProfileScreenBody> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  final _page = PageController(viewportFraction: 0.65);

  int _index = 0;
  bool _isSaving = false;
  bool _loaded = false;
  String? _profileId;
  bool _isRedirecting = false;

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

  Future<void> _saveProfile(ProfileData profile) async {
    final isValid = _formKey.currentState?.validate() ?? false;
    if (!isValid) return;

    final trimmedName = _nameController.text.trim();
    FocusScope.of(context).unfocus();
    setState(() => _isSaving = true);

    final prefs = await ref.read(sharedPreferencesProvider.future);
    final existing = findProfileByName(prefs, trimmedName);
    if (existing != null && existing.id != profile.id) {
      if (mounted) {
        setState(() => _isSaving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          buildAppSnackBar(
            'Baker name "$trimmedName" is already taken. Pick another.',
            icon: Icons.error_outline_rounded,
            accentColor: const Color(0xFFFF6E6E),
          ),
        );
      }
      return;
    }

    final updated = ProfileData(
      id: profile.id,
      name: trimmedName,
      avatarIndex: _index,
    );

    await saveProfile(prefs, updated);
    ref.invalidate(sharedPreferencesProvider);
    ref.invalidate(activeProfileProvider);

    if (!mounted) return;
    setState(() => _isSaving = false);
    ScaffoldMessenger.of(context).showSnackBar(
      buildAppSnackBar(
        'Profile updated! Fresh apron, fresh vibes.',
        icon: Icons.check_circle_outline_rounded,
        accentColor: const Color(0xFF00F5A0),
      ),
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final profileAsync = ref.watch(activeProfileProvider);
    return profileAsync.when(
      data: (profile) {
        if (profile == null) {
          _redirectAway();
          return const Scaffold(
            backgroundColor: Colors.transparent,
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (!_loaded || _profileId != profile.id) {
          _profileId = profile.id;
          _nameController.text = profile.name;
          _index = profile.avatarIndex;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (_page.hasClients) {
              _page.jumpToPage(_index);
            }
          });
          _loaded = true;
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
              body: SafeArea (
                bottom: false,
                child: SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: MediaQuery.of(context).size.height,
                    ),
                    child: IntrinsicHeight(
                      child: Form(
                        key: _formKey,
                        child: Column(
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 20),
                              child: Row(
                                children: [
                                  InkWell(
                                    onTap: () => Navigator.of(context).pop(),
                                    child: Ink.image(
                                      image: Image.asset(Images.btnAction).image,
                                      width: 48,
                                      height: 48,
                                      fit: BoxFit.fill,
                                      child: const Center(
                                        child: Icon(
                                          Icons.keyboard_arrow_left,
                                          color: Colors.white,
                                          size: 32,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: const [
                                        StrokeText(
                                          text: 'Profile',
                                          fontSize: 32,
                                        ),
                                        SizedBox(height: 6),
                                        StrokeText(
                                          text: 'Refresh your name or switch up your avatar',
                                          fontSize: 18,
                                          strokeWidth: 2,
                                          shadowOffset: Offset(0, 2),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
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
                                    label: 'Save profile',
                                    fontSize: 24,
                                    onPressed: _isSaving
                                        ? null
                                        : () {
                                            _saveProfile(profile);
                                          },
                                    busy: _isSaving,
                                    enabled: !_isSaving,
                                  ),
                                  const SizedBox(height: 20),
                                  PrimaryButton(
                                    label: 'Log out',
                                    fontSize: 24,
                                    onPressed: _isSaving
                                        ? null
                                        : () {
                                            _confirmLogout(context, ref);
                                          },
                                    enabled: !_isSaving,
                                  ),
                                  const SizedBox(height: 16),
                                  PrimaryButton(
                                    label: 'Delete profile',
                                    fontSize: 24,
                                    backgroundAsset: Images.buttonPink,
                                    strokeColor: const Color(0xFFC92B7F),
                                    onPressed: _isSaving
                                        ? null
                                        : () {
                                            _confirmDeleteAccount(context, ref);
                                          },
                                    enabled: !_isSaving,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 36),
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
      },
      loading: () =>
          const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (e, _) => Scaffold(body: Center(child: Text('Error: $e'))),
    );
  }

  void _redirectAway() {
    if (_isRedirecting) return;
    _isRedirecting = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final prefs = await ref.read(sharedPreferencesProvider.future);
      final profiles = readAllProfiles(prefs);
      if (!mounted) return;
      final route = profiles.isEmpty
          ? CreateAccountScreen.routeName
          : LoginScreen.routeName;
      Navigator.of(context)
          .pushNamedAndRemoveUntil(route, (route) => false);
    });
  }
}

Future<void> _confirmDeleteAccount(BuildContext context, WidgetRef ref) async {
  final confirmed =
      await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (context) {
          return Dialog(
            backgroundColor: Colors.transparent,
            insetPadding: const EdgeInsets.symmetric(horizontal: 24),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(40),
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFFFDF5FF),
                    Color(0xFFFFE3F1),
                  ],
                ),
                border: Border.all(
                  color: const Color(0xFFFF93C0).withValues(alpha: 0.35),
                  width: 1.6,
                ),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x22000000),
                    blurRadius: 28,
                    offset: Offset(0, 18),
                  ),
                ],
              ),
              padding: const EdgeInsets.fromLTRB(28, 32, 28, 28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 74,
                    height: 74,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          Color(0xFFFFF5FB),
                          Color(0xFFFF8DAF),
                        ],
                        center: Alignment.center,
                        radius: 0.72,
                        stops: [0.45, 1],
                      ),
                    ),
                    child: const Icon(
                      Icons.delete_outline_rounded,
                      color: Color(0xFFB53676),
                      size: 36,
                    ),
                  ),
                  const SizedBox(height: 20),
                  const StrokeText(
                    text: 'Delete Profile?',
                    fontSize: 30,
                    strokeWidth: 2.4,
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'This will erase your baker name, avatar, and progress.\nAre you sure you want to remove this profile?',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Color(0xFF5D4C73),
                      fontSize: 16,
                      height: 1.35,
                      decoration: TextDecoration.none,
                    ),
                  ),
                  const SizedBox(height: 28),
                  PrimaryButton(
                    label: 'Delete profile',
                    fontSize: 24,
                    backgroundAsset: Images.buttonPink,
                    strokeColor: const Color(0xFFC92B7F),
                    onPressed: () => Navigator.of(context).pop(true),
                  ),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(false),
                    child: const OutlinedText(
                      text: 'Keep my profile',
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ) ??
      false;

  if (!confirmed) return;

  final prefs = await ref.read(sharedPreferencesProvider.future);
  final profile = await ref.read(activeProfileProvider.future);
  if (profile == null) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        buildAppSnackBar(
          'No active baker profile to delete.',
          icon: Icons.info_outline_rounded,
          accentColor: const Color(0xFFFFAF28),
        ),
      );
    }
    return;
  }

  await deleteProfile(prefs, profile.id);
  ref.invalidate(sharedPreferencesProvider);
  ref.invalidate(activeProfileProvider);
  ref.invalidate(playerProgressProvider);

  final remaining = readAllProfiles(prefs);
  if (!context.mounted) return;

  final nextRoute =
      remaining.isEmpty ? CreateAccountScreen.routeName : LoginScreen.routeName;
  Navigator.of(context)
      .pushNamedAndRemoveUntil(nextRoute, (route) => false);
}

Future<void> _confirmLogout(BuildContext context, WidgetRef ref) async {
  final confirmed =
      await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          backgroundColor: const Color(0xFF141414),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Text(
            'Close bakery for now?',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
          ),
          content: const Text(
            'You will return to the welcome screen and can reopen the bakery anytime.',
            style: TextStyle(color: Colors.white70),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFFFAF28),
                foregroundColor: Colors.black,
              ),
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Confirm'),
            ),
          ],
        ),
      ) ??
      false;

  if (!confirmed) return;

  final prefs = await ref.read(sharedPreferencesProvider.future);
  await clearActiveProfile(prefs);
  ref.invalidate(sharedPreferencesProvider);
  ref.invalidate(activeProfileProvider);
  ref.invalidate(playerProgressProvider);

  final remaining = readAllProfiles(prefs);
  if (!context.mounted) return;

  final nextRoute =
      remaining.isEmpty ? CreateAccountScreen.routeName : LoginScreen.routeName;
  Navigator.of(context)
      .pushNamedAndRemoveUntil(nextRoute, (route) => false);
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
            color: selected ? const Color(0x88FF699E) : Colors.transparent,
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
