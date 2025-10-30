import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sweetbonitabakery/widgets/outlined_text.dart';

import '../helpers/image_paths.dart';
import '../models/user_recipe.dart';
import '../providers/user_recipes_provider.dart';
import '../widgets/input.dart';
import '../widgets/primary_button.dart';
import '../widgets/stroke_text.dart';
import '../widgets/snackbar.dart';

class UserRecipeFormScreen extends ConsumerStatefulWidget {
  const UserRecipeFormScreen({
    super.key,
    this.initialRecipe,
  });

  final UserRecipe? initialRecipe;

  bool get isEditing => initialRecipe != null;

  @override
  ConsumerState<UserRecipeFormScreen> createState() =>
      _UserRecipeFormScreenState();
}

class _UserRecipeFormScreenState
    extends ConsumerState<UserRecipeFormScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _categoryController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _ingredientsController;
  late final TextEditingController _stepsController;
  late final PageController _pageController;

  int _selectedImageIndex = 0;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final recipe = widget.initialRecipe;
    final initialIndex =
        recipe != null ? Images.cakes.indexOf(recipe.imageAsset) : 0;
    _selectedImageIndex = (initialIndex >= 0 &&
            initialIndex < Images.cakes.length)
        ? initialIndex
        : 0;
    _nameController = TextEditingController(text: recipe?.name ?? '');
    _categoryController =
        TextEditingController(text: recipe?.category ?? '');
    _descriptionController =
        TextEditingController(text: recipe?.description ?? '');
    _ingredientsController = TextEditingController(
      text: recipe?.ingredients.join('\n') ?? '',
    );
    _stepsController = TextEditingController(
      text: recipe?.steps.join('\n') ?? '',
    );
    _pageController = PageController(
      viewportFraction: 0.65,
      initialPage: _selectedImageIndex,
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _categoryController.dispose();
    _descriptionController.dispose();
    _ingredientsController.dispose();
    _stepsController.dispose();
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
          child: Image.asset(Images.backgroundC, fit: BoxFit.cover),
        ),
        Scaffold(
          backgroundColor: Colors.transparent,
          body: SafeArea(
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
                          padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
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
                                  children: [
                                    StrokeText(
                                      text: widget.isEditing
                                        ? 'Edit Recipe'
                                        : 'Create Recipe',
                                      fontSize: 32,
                                    ),
                                    SizedBox(height: 6),
                                    StrokeText(
                                      text: widget.isEditing
                                        ? 'Update your signature bake and keep your menu fresh'
                                        : 'Design a custom bake to add to your personal collection',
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
                            controller: _pageController,
                            onPageChanged: (index) =>
                                setState(() => _selectedImageIndex = index),
                            itemCount: Images.cakes.length,
                            itemBuilder: (_, index) {
                              final asset = Images.cakes[index];
                              final bool selected =
                                  index == _selectedImageIndex;
                              return _CakeCard(
                                asset: asset,
                                selected: selected,
                                onTap: () {
                                  setState(() => _selectedImageIndex = index);
                                  _pageController.animateToPage(
                                    index,
                                    duration:
                                        const Duration(milliseconds: 220),
                                    curve: Curves.easeOut,
                                  );
                                },
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: 24),
                        Container(
                          margin: const EdgeInsets.symmetric(horizontal: 40),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Input(
                                controller: _nameController,
                                labelText: 'Recipe name',
                                hintText: 'e.g. Caramel Popcorn Cake',
                                textCapitalization: TextCapitalization.words,
                                validator: (value) {
                                  if (value == null || value.trim().isEmpty) {
                                    return 'Give your recipe a name';
                                  }
                                  return null;
                                },
                                enabled: !_isSaving,
                              ),
                              const SizedBox(height: 18),
                              Input(
                                controller: _categoryController,
                                labelText: 'Category',
                                hintText: 'e.g. Cakes',
                                textCapitalization:
                                    TextCapitalization.words,
                                validator: (value) {
                                  if (value == null || value.trim().isEmpty) {
                                    return 'Pick a category for filtering';
                                  }
                                  return null;
                                },
                                enabled: !_isSaving,
                              ),
                              const SizedBox(height: 18),
                              Input(
                                controller: _descriptionController,
                                labelText: 'Description',
                                hintText:
                                    'Describe what makes this bake special',
                                maxLines: 3,
                                minLines: 3,
                                style: const TextStyle(color: Color(0xCC00B8D3), fontSize: 18),
                                validator: (value) {
                                  if (value == null || value.trim().isEmpty) {
                                    return 'Give a short description';
                                  }
                                  return null;
                                },
                                enabled: !_isSaving,
                              ),
                              const SizedBox(height: 18),
                              Input(
                                controller: _ingredientsController,
                                labelText: 'Ingredients (one per line)',
                                hintText: 'e.g. 2 cups flour',
                                maxLines: 6,
                                minLines: 4,
                                style: const TextStyle(color: Color(0xCC00B8D3), fontSize: 18),
                                textCapitalization:
                                    TextCapitalization.sentences,
                                validator: (value) {
                                  final lines =
                                      _splitMultiline(value ?? '');
                                  if (lines.isEmpty) {
                                    return 'Add at least one ingredient';
                                  }
                                  return null;
                                },
                                enabled: !_isSaving,
                              ),
                              const SizedBox(height: 18),
                              Input(
                                controller: _stepsController,
                                labelText: 'Steps (one per line)',
                                hintText: 'e.g. Preheat oven to 180°C',
                                maxLines: 8,
                                minLines: 4,
                                style: const TextStyle(color: Color(0xCC00B8D3), fontSize: 18),
                                textCapitalization:
                                    TextCapitalization.sentences,
                                validator: (value) {
                                  final lines =
                                      _splitMultiline(value ?? '');
                                  if (lines.isEmpty) {
                                    return 'Add at least one step';
                                  }
                                  return null;
                                },
                                enabled: !_isSaving,
                              ),
                              const SizedBox(height: 28),
                              PrimaryButton(
                                label: widget.isEditing
                                    ? 'Save changes'
                                    : 'Save recipe',
                                fontSize: 24,
                                onPressed: _isSaving ? null : _handleSave,
                                busy: _isSaving,
                                enabled: !_isSaving,
                              ),
                              if (widget.isEditing) ...[
                                const SizedBox(height: 18),
                                PrimaryButton(
                                  onPressed:
                                      _isSaving ? null : _confirmDelete,
                                  label: 'Delete recipe',
                                  fontSize: 24,
                                  busy: _isSaving,
                                  enabled: !_isSaving,
                                  backgroundAsset: Images.buttonPink,
                                  strokeColor: Color(0xFFC92B7F),
                                ),
                              ],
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
  }

  Future<void> _handleSave() async {
    final isValid = _formKey.currentState?.validate() ?? false;
    if (!isValid) return;

    final ingredients = _splitMultiline(_ingredientsController.text);
    final steps = _splitMultiline(_stepsController.text);
    if (ingredients.isEmpty || steps.isEmpty) return;

    setState(() => _isSaving = true);

    final recipe = UserRecipe(
      id: widget.initialRecipe?.id ?? generateUserRecipeId(),
      name: _nameController.text.trim(),
      category: _categoryController.text.trim().isEmpty
          ? 'Custom'
          : _categoryController.text.trim(),
      description: _descriptionController.text.trim(),
      ingredients: ingredients,
      steps: steps,
      imageAsset: Images.cakes[_selectedImageIndex],
    );

    final notifier = ref.read(userRecipesControllerProvider.notifier);
    await notifier.addRecipe(recipe);

    if (!mounted) return;
    setState(() => _isSaving = false);

    ScaffoldMessenger.of(context).showSnackBar(
      buildAppSnackBar(
        widget.isEditing
            ? 'Recipe updated!'
            : 'Recipe added to your collection!',
        icon: Icons.check_circle_outline,
        accentColor: const Color(0xFF00F5A0),
      ),
    );
    Navigator.of(context).pop(recipe);
  }

  Future<void> _confirmDelete() async {
    final confirmed = await showDialog<bool>(
          context: context,
          barrierDismissible: false,
          builder: (context) {
            return Dialog(
              backgroundColor: Colors.transparent,
              insetPadding: const EdgeInsets.symmetric(horizontal: 28),
              child: Container(
                padding: const EdgeInsets.fromLTRB(28, 32, 28, 28),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(42),
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0xFFFFF0F7),
                      Color(0xFFFFDEE8),
                    ],
                  ),
                  border: Border.all(
                    color: const Color(0xFFFF96B6).withValues(alpha: 0.45),
                    width: 1.4,
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x22000000),
                      blurRadius: 24,
                      offset: Offset(0, 16),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const StrokeText(
                      text: 'Delete Recipe?',
                      fontSize: 28,
                      strokeWidth: 2.2,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'This will permanently remove the recipe from your collection.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Color(0xFF6A5B7F),
                        fontSize: 15,
                        height: 1.35,
                        decoration: TextDecoration.none,
                      ),
                    ),
                    const SizedBox(height: 26),
                    PrimaryButton(
                      label: 'Delete recipe',
                      fontSize: 24,
                      backgroundAsset: Images.buttonPink,
                      strokeColor: Color(0xFFC92B7F),
                      onPressed: () => Navigator.of(context).pop(true),
                    ),
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(false),
                      child: const OutlinedText(
                        text: 'Keep it',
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

    setState(() => _isSaving = true);
    final recipeId = widget.initialRecipe!.id;
    await ref
        .read(userRecipesControllerProvider.notifier)
        .deleteRecipe(recipeId);

    if (!mounted) return;
    setState(() => _isSaving = false);

    ScaffoldMessenger.of(context).showSnackBar(
      buildAppSnackBar(
        'Recipe deleted',
        icon: Icons.delete_outline,
        accentColor: const Color(0xFFFF6E6E),
      ),
    );
    Navigator.of(context).pop();
  }

  List<String> _splitMultiline(String value) {
    return value
        .split(RegExp(r'\r?\n'))
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .toList(growable: false);
  }
}

class _CakeCard extends StatelessWidget {
  const _CakeCard({
    required this.asset,
    required this.selected,
    required this.onTap,
  });

  final String asset;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AnimatedScale(
      scale: selected ? 1.0 : 0.9,
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              gradient: selected
                  ? const RadialGradient(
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
                color: selected
                    ? const Color(0x88FF699E)
                    : const Color(0x22FF699E),
                width: 3,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: AspectRatio(
              aspectRatio: 1,
              child: Image.asset(
                asset,
                fit: BoxFit.cover,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
