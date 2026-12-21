import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../models/unsent_letter.dart';
import '../../providers/auth_provider.dart';
import '../../providers/unsent_letter_provider.dart';
import '../../services/haptics_service.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_gradient_background.dart';
import '../../widgets/curved_gradient_header.dart';
import '../../widgets/mascot_widget.dart';

class UnsentLetterScreen extends StatefulWidget {
  const UnsentLetterScreen({super.key, this.autoLoad = true});

  final bool autoLoad;

  @override
  State<UnsentLetterScreen> createState() => _UnsentLetterScreenState();
}

class _UnsentLetterScreenState extends State<UnsentLetterScreen> {
  final _titleController = TextEditingController();
  final _contentController = TextEditingController();

  int _activeTab = 0; // 0: Escribir, 1: Guardadas
  bool _isReleasing = false;

  @override
  void initState() {
    super.initState();
    if (widget.autoLoad) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final userId = context.read<AuthProvider>().user?.id;
        context.read<UnsentLetterProvider>().load(userId: userId);
      });
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  Future<void> _saveLetter() async {
    FocusScope.of(context).unfocus();
    final content = _contentController.text.trim();
    if (content.length < 3) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Escribe unas palabras antes de guardar tu carta.'),
          ),
        );
      return;
    }

    final userId = context.read<AuthProvider>().user?.id;
    final provider = context.read<UnsentLetterProvider>();
    final saved = await provider.saveLetter(
      userId: userId,
      title: _titleController.text,
      content: content,
    );

    if (!mounted) return;
    if (saved != null) {
      HapticsService.instance.mediumImpact();
      _titleController.clear();
      _contentController.clear();
      setState(() => _activeTab = 1);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text(
              'Carta guardada en privado en este dispositivo.',
            ),
          ),
        );
    } else if (provider.errorMessage != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(provider.errorMessage!),
            backgroundColor: AppColors.error,
          ),
        );
    }
  }

  Future<void> _releaseAndDiscard() async {
    FocusScope.of(context).unfocus();
    final hasText =
        _titleController.text.trim().isNotEmpty ||
        _contentController.text.trim().isNotEmpty;
    if (!hasText) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Escribe lo que necesites soltar primero.'),
          ),
        );
      return;
    }

    HapticsService.instance.mediumImpact();
    setState(() => _isReleasing = true);

    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    await Future<void>.delayed(
      Duration(milliseconds: reduceMotion ? 40 : 420),
    );
    if (!mounted) return;

    _titleController.clear();
    _contentController.clear();
    setState(() => _isReleasing = false);

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text(
            'Soltaste esas palabras. No quedaron guardadas en ningún lado.',
          ),
        ),
      );
  }

  Future<void> _confirmDeleteLetter(UnsentLetterModel letter) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar carta'),
        content: const Text(
          'Esta carta se borrará permanentemente de este dispositivo. ¿Deseas continuar?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    final userId = context.read<AuthProvider>().user?.id;
    final ok = await context.read<UnsentLetterProvider>().deleteLetter(
      userId: userId,
      letterId: letter.id,
    );
    if (!mounted) return;
    if (ok) {
      HapticsService.instance.lightImpact();
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Carta eliminada de este dispositivo.')),
        );
    }
  }

  void _openLetterReader(UnsentLetterModel letter) {
    HapticsService.instance.selectionClick();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) => _LetterReaderSheet(
        letter: letter,
        onDelete: () {
          Navigator.of(sheetCtx).pop();
          _confirmDeleteLetter(letter);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<UnsentLetterProvider>();
    final textTheme = Theme.of(context).textTheme;
    final savedCount = provider.letters.length;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.lightStatusBar,
      child: AppGradientBackground(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: Column(
            children: [
              CurvedGradientHeader(
                padding: const EdgeInsets.fromLTRB(16, 10, 20, 22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Semantics(
                          identifier: 'btn_letter_back',
                          label: 'Volver',
                          button: true,
                          child: IconButton(
                            onPressed: () => Navigator.of(context).maybePop(),
                            style: IconButton.styleFrom(
                              backgroundColor: Colors.white.withValues(
                                alpha: 0.2,
                              ),
                              foregroundColor: AppColors.onPrimary,
                            ),
                            icon: const Icon(Icons.arrow_back_rounded),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Carta que no se envía',
                            style: textTheme.headlineLarge?.copyWith(
                              color: AppColors.onPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Padding(
                      padding: const EdgeInsets.only(left: 8),
                      child: Text(
                        'Desahógate sin filtros. Se guarda cifrada solo en este teléfono.',
                        style: textTheme.bodyMedium?.copyWith(
                          color: AppColors.onPrimary.withValues(alpha: 0.92),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Segmented Tabs ("Escribir" / "Guardadas")
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.pageMargin,
                  AppSpacing.lg,
                  AppSpacing.pageMargin,
                  AppSpacing.sm,
                ),
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceHigh,
                    borderRadius: BorderRadius.circular(AppRadii.pill),
                  ),
                  child: Row(
                    children: [
                      _LetterTab(
                        label: 'Escribir',
                        selected: _activeTab == 0,
                        semanticsId: 'tab_letter_write',
                        onTap: () {
                          HapticsService.instance.selectionClick();
                          setState(() => _activeTab = 0);
                        },
                      ),
                      const SizedBox(width: 4),
                      _LetterTab(
                        label: savedCount > 0
                            ? 'Guardadas ($savedCount)'
                            : 'Guardadas',
                        selected: _activeTab == 1,
                        semanticsId: 'tab_letter_saved',
                        onTap: () {
                          HapticsService.instance.selectionClick();
                          setState(() => _activeTab = 1);
                        },
                      ),
                    ],
                  ),
                ),
              ),

              Expanded(
                child: _activeTab == 0
                    ? _buildComposer(context, provider)
                    : _buildSavedList(context, provider),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildComposer(BuildContext context, UnsentLetterProvider provider) {
    final textTheme = Theme.of(context).textTheme;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.pageMargin,
        AppSpacing.sm,
        AppSpacing.pageMargin,
        AppSpacing.section,
      ),
      child: AnimatedOpacity(
        opacity: _isReleasing ? 0.0 : 1.0,
        duration: const Duration(milliseconds: 380),
        curve: Curves.easeOut,
        child: AnimatedScale(
          scale: _isReleasing ? 0.94 : 1.0,
          duration: const Duration(milliseconds: 380),
          curve: Curves.easeOut,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primaryContainer.withValues(alpha: 0.65),
                  borderRadius: BorderRadius.circular(AppRadii.regular),
                  border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.14),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.lock_outline_rounded,
                      size: 17,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '100% privada en tu teléfono · Nunca se envía ni se sube al servidor.',
                        style: textTheme.labelSmall?.copyWith(
                          color: AppColors.onPrimaryContainer,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              AppCard(
                padding: const EdgeInsets.all(AppSpacing.xl),
                borderRadius: AppRadii.xl,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Título (opcional)',
                      style: textTheme.labelMedium?.copyWith(
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Semantics(
                      identifier: 'input_letter_title',
                      label: 'Título opcional de la carta',
                      textField: true,
                      child: TextField(
                        controller: _titleController,
                        maxLength: 80,
                        decoration: const InputDecoration(
                          counterText: '',
                          hintText: 'Ej. Lo que me quedó por decir...',
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      'Tu carta',
                      style: textTheme.labelMedium?.copyWith(
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Semantics(
                      identifier: 'input_letter_content',
                      label: 'Contenido de la carta que no se envía',
                      textField: true,
                      child: TextField(
                        controller: _contentController,
                        minLines: 7,
                        maxLines: 14,
                        decoration: const InputDecoration(
                          hintText:
                              'Escribe todo lo que sientes ahora mismo, sin editar ni censurarte...',
                          alignLabelWithHint: true,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              AppButton(
                label: 'Guardar en privado',
                semanticsId: 'btn_letter_save',
                isLoading: provider.isSaving,
                leading: const Icon(
                  Icons.bookmark_border_rounded,
                  size: 19,
                  color: AppColors.onPrimary,
                ),
                onPressed: _isReleasing ? null : _saveLetter,
              ),
              const SizedBox(height: AppSpacing.md),
              AppButton(
                label: 'Soltar y borrar',
                variant: AppButtonVariant.secondary,
                semanticsId: 'btn_letter_release',
                leading: const Icon(
                  Icons.air_rounded,
                  size: 19,
                  color: AppColors.primary,
                ),
                onPressed: _isReleasing ? null : _releaseAndDiscard,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSavedList(BuildContext context, UnsentLetterProvider provider) {
    final textTheme = Theme.of(context).textTheme;

    if (provider.isLoading && provider.letters.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }

    if (provider.letters.isEmpty) {
      return ListView(
        padding: const EdgeInsets.all(AppSpacing.pageMargin),
        children: [
          AppCard(
            padding: const EdgeInsets.all(AppSpacing.section),
            child: Column(
              children: [
                const MascotWidget(
                  variant: MascotVariant.welcome,
                  mood: MascotMood.empty,
                  size: 76,
                  animate: false,
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'Aún no tienes cartas guardadas',
                  textAlign: TextAlign.center,
                  style: textTheme.titleMedium,
                ),
                const SizedBox(height: 6),
                Text(
                  'Cuando necesites desahogarte, puedes escribir aquí y elegir si guardarla en privado o soltarla al terminar.',
                  textAlign: TextAlign.center,
                  style: textTheme.bodyMedium?.copyWith(
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                AppButton(
                  label: 'Escribir una carta',
                  semanticsId: 'btn_letter_start_writing',
                  fullWidth: false,
                  onPressed: () {
                    HapticsService.instance.selectionClick();
                    setState(() => _activeTab = 0);
                  },
                ),
              ],
            ),
          ),
        ],
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.pageMargin,
        AppSpacing.sm,
        AppSpacing.pageMargin,
        AppSpacing.section,
      ),
      itemCount: provider.letters.length,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
      itemBuilder: (context, index) {
        final letter = provider.letters[index];
        return AppCard(
          borderRadius: AppRadii.lg,
          padding: const EdgeInsets.fromLTRB(16, 14, 10, 14),
          semanticsId: 'card_unsent_letter_${letter.id}',
          semanticsLabel: '${letter.displayTitle}, ${letter.formattedDate}',
          onTap: () => _openLetterReader(letter),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppColors.softPeach,
                  borderRadius: BorderRadius.circular(AppRadii.sm),
                ),
                child: const Icon(
                  Icons.mail_outline_rounded,
                  color: AppColors.onSecondary,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      letter.displayTitle,
                      style: textTheme.titleMedium,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      letter.formattedDate,
                      style: textTheme.labelSmall?.copyWith(
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      letter.content,
                      style: textTheme.bodyMedium?.copyWith(
                        color: AppColors.onSurfaceVariant,
                        height: 1.4,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              Semantics(
                identifier: 'btn_delete_letter_${letter.id}',
                label: 'Eliminar carta ${letter.displayTitle}',
                button: true,
                child: IconButton(
                  tooltip: 'Eliminar carta',
                  onPressed: () => _confirmDeleteLetter(letter),
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    color: AppColors.onSurfaceVariant,
                    size: 20,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _LetterTab extends StatelessWidget {
  const _LetterTab({
    required this.label,
    required this.selected,
    required this.semanticsId,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final String semanticsId;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Semantics(
        identifier: semanticsId,
        label: label,
        selected: selected,
        button: true,
        child: Material(
          color: selected ? AppColors.surfaceLowest : Colors.transparent,
          borderRadius: BorderRadius.circular(AppRadii.pill),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(AppRadii.pill),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Text(
                label,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: selected
                      ? AppColors.primary
                      : AppColors.onSurfaceVariant,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LetterReaderSheet extends StatelessWidget {
  const _LetterReaderSheet({required this.letter, required this.onDelete});

  final UnsentLetterModel letter;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.78,
      ),
      decoration: const BoxDecoration(
        gradient: AppTheme.sheetGradient,
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.xl)),
      ),
      padding: EdgeInsets.fromLTRB(
        AppSpacing.pageMargin,
        AppSpacing.md,
        AppSpacing.pageMargin,
        MediaQuery.of(context).padding.bottom + AppSpacing.lg,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.outlineVariant,
                borderRadius: BorderRadius.circular(AppRadii.pill),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(letter.displayTitle, style: textTheme.headlineMedium),
                    const SizedBox(height: 2),
                    Text(
                      letter.formattedDate,
                      style: textTheme.labelSmall?.copyWith(
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ),
              Semantics(
                identifier: 'btn_close_letter_reader',
                label: 'Cerrar carta',
                button: true,
                child: IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Flexible(
            child: SingleChildScrollView(
              child: Container(
                padding: const EdgeInsets.all(AppSpacing.lg),
                decoration: BoxDecoration(
                  color: AppColors.surfaceLowest,
                  borderRadius: BorderRadius.circular(AppRadii.lg),
                  border: Border.all(color: AppColors.outlineVariant),
                ),
                child: Text(
                  letter.content,
                  style: textTheme.bodyLarge?.copyWith(
                    color: AppColors.onSurface,
                    height: 1.65,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              Expanded(
                child: AppButton(
                  label: 'Eliminar',
                  variant: AppButtonVariant.danger,
                  semanticsId: 'btn_reader_delete_letter',
                  onPressed: onDelete,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: AppButton(
                  label: 'Cerrar',
                  semanticsId: 'btn_reader_close_letter',
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
