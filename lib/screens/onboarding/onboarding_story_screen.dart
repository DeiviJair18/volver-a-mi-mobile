import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_card.dart';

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
      value: AppTheme.darkStatusBar,
      child: Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.pageMargin),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Top Progress Header 2/3
              Row(
                children: [
                  Semantics(
                    identifier: 'btn_back_onboarding_basic',
                    label: 'Volver atrás',
                    button: true,
                    child: IconButton.outlined(
                      onPressed: () => context.pop(),
                      style: IconButton.styleFrom(
                        backgroundColor: AppColors.surfaceLowest,
                        side: const BorderSide(color: AppColors.outlineVariant),
                      ),
                      icon: const Icon(Icons.arrow_back_rounded),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadii.pill),
                      child: const LinearProgressIndicator(
                        value: 2 / 3,
                        minHeight: 8,
                        backgroundColor: AppColors.primaryContainer,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          AppColors.primary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Text('2/3', style: AppTheme.monoStyle()),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                'Antes de ayudarte, quiero conocerte',
                style: textTheme.headlineLarge,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Escribe libremente lo que estás viviendo hoy, sin filtros ni prisa.',
                style: textTheme.bodyMedium?.copyWith(
                  color: AppColors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: AppSpacing.xl),

              // Spacious Story Textarea Card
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

              // Privacy Note Pill
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: AppColors.surfaceLow,
                  borderRadius: BorderRadius.circular(AppRadii.lg),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.lock_outline_rounded,
                      color: AppColors.primary,
                      size: 20,
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Text(
                        'Tu historia es privada y nos ayuda a acompañarte mejor',
                        style: textTheme.bodyMedium?.copyWith(
                          color: AppColors.onTertiaryContainer,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: AppSpacing.xl),
              AppButton(
                label: 'Continuar',
                semanticsId: 'btn_continue',
                onPressed: _handleContinue,
              ),
            ],
          ),
        ),
      ),
    ),
    );
  }
}
