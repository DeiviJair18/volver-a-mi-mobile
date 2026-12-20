import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_gradient_background.dart';
import '../../widgets/curved_gradient_header.dart';

class OnboardingStoryScreen extends StatefulWidget {
  const OnboardingStoryScreen({super.key});

  @override
  State<OnboardingStoryScreen> createState() => _OnboardingStoryScreenState();
}

class _OnboardingStoryScreenState extends State<OnboardingStoryScreen> {
  late final TextEditingController _storyController;
  String? _validationError;

  @override
  void initState() {
    super.initState();
    final draft = context.read<AuthProvider>().draftRawStory;
    _storyController = TextEditingController(text: draft);
  }

  @override
  void dispose() {
    _storyController.dispose();
    super.dispose();
  }

  void _handleContinue() {
    FocusScope.of(context).unfocus();
    final story = _storyController.text.trim();
    if (story.length < 15) {
      setState(() {
        _validationError =
            'Cuéntanos un poquito más (al menos 15 caracteres) para acompañarte mejor.';
      });
      return;
    }

    setState(() => _validationError = null);
    context.read<AuthProvider>().updateDraftStory(story);
    context.push('/onboarding/transition');
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.lightStatusBar,
      child: AppGradientBackground(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Curved Indigo/Lavender Header with Progress 2/3
            CurvedGradientHeader(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Semantics(
                        identifier: 'btn_back_onboarding_basic',
                        label: 'Volver atrás',
                        button: true,
                        child: IconButton(
                          onPressed: () => context.pop(),
                          style: IconButton.styleFrom(
                            backgroundColor: Colors.white.withValues(
                              alpha: 0.2,
                            ),
                            foregroundColor: AppColors.onPrimary,
                          ),
                          icon: const Icon(Icons.arrow_back_rounded),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(AppRadii.pill),
                          child: LinearProgressIndicator(
                            value: 2 / 3,
                            minHeight: 8,
                            backgroundColor: Colors.white.withValues(
                              alpha: 0.24,
                            ),
                            valueColor: const AlwaysStoppedAnimation<Color>(
                              AppColors.accentLime,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(AppRadii.pill),
                        ),
                        child: Text(
                          '2/3',
                          style: AppTheme.monoStyle(
                            color: AppColors.onPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    'Antes de ayudarte, quiero conocerte',
                    style: textTheme.headlineLarge?.copyWith(
                      color: AppColors.onPrimary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Escribe libremente lo que estás viviendo hoy, sin filtros ni prisa.',
                    style: textTheme.bodyMedium?.copyWith(
                      color: AppColors.onPrimary.withValues(alpha: 0.9),
                    ),
                  ),
                ],
              ),
            ),

            // Story Textarea Card + Privacy Note
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.pageMargin,
                  AppSpacing.xl,
                  AppSpacing.pageMargin,
                  AppSpacing.md,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: AppCard(
                        padding: const EdgeInsets.all(AppSpacing.xl),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(
                              child: Semantics(
                                identifier: 'input_story',
                                label: 'Cuéntame tu historia',
                                textField: true,
                                child: TextField(
                                  key: const Key('input_story'),
                                  controller: _storyController,
                                  maxLines: null,
                                  expands: true,
                                  maxLength: 5000,
                                  textAlignVertical: TextAlignVertical.top,
                                  onChanged: (_) {
                                    if (_validationError != null) {
                                      setState(() => _validationError = null);
                                    }
                                  },
                                  style: textTheme.bodyLarge,
                                  decoration: const InputDecoration(
                                    hintText:
                                        'Por ejemplo: Terminamos hace tres semanas y todavía me cuesta aceptar que ya no hablamos cada mañana. Quiero volver a sentirme en paz conmigo...',
                                    filled: false,
                                    border: InputBorder.none,
                                    enabledBorder: InputBorder.none,
                                    focusedBorder: InputBorder.none,
                                    contentPadding: EdgeInsets.zero,
                                    counterText: '',
                                  ),
                                ),
                              ),
                            ),
                            if (_validationError != null) ...[
                              const SizedBox(height: 8),
                              Text(
                                _validationError!,
                                style: textTheme.labelSmall?.copyWith(
                                  color: AppColors.error,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceLow,
                        borderRadius: BorderRadius.circular(AppRadii.lg),
                        border: Border.all(color: AppColors.primaryContainer),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            decoration: const BoxDecoration(
                              color: AppColors.surfaceLowest,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.lock_outline_rounded,
                              color: AppColors.primary,
                              size: 18,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Text(
                              'Tu historia es privada, cifrada y solo nos ayuda a acompañarte mejor.',
                              style: textTheme.bodyMedium?.copyWith(
                                color: AppColors.onTertiaryContainer,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Footer CTA
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.pageMargin,
                  AppSpacing.xs,
                  AppSpacing.pageMargin,
                  AppSpacing.lg,
                ),
                child: AppButton(
                  label: 'Continuar',
                  semanticsId: 'btn_continue',
                  onPressed: _handleContinue,
                ),
              ),
            ),
          ],
        ),
        ),
      ),
    );
  }
}
