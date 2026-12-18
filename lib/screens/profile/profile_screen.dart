import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../providers/auth_provider.dart';
import '../../providers/chat_provider.dart';
import '../../providers/community_provider.dart';
import '../../providers/home_provider.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_card.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _situationController = TextEditingController();
  final _difficultyController = TextEditingController();
  final _thoughtsController = TextEditingController();
  final _triggersController = TextEditingController();
  final _needController = TextEditingController();
  final _goalController = TextEditingController();
  final _summaryController = TextEditingController();
  bool _hydrated = false;

  static const _monthsEs = [
    'enero',
    'febrero',
    'marzo',
    'abril',
    'mayo',
    'junio',
    'julio',
    'agosto',
    'septiembre',
    'octubre',
    'noviembre',
    'diciembre',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final auth = context.read<AuthProvider>();
      await auth.loadContext();
      if (mounted) {
        _syncControllers();
      }
    });
  }

  void _syncControllers() {
    final ctx = context.read<AuthProvider>().userContext;
    if (ctx == null) return;
    _situationController.text = ctx.situation ?? '';
    _difficultyController.text = ctx.mainDifficulty ?? '';
    _thoughtsController.text = ctx.recurringThoughts ?? '';
    _triggersController.text = ctx.triggers ?? '';
    _needController.text = ctx.emotionalNeed ?? '';
    _goalController.text = ctx.goal ?? '';
    _summaryController.text = ctx.aiSummary ?? '';
    _hydrated = true;
  }

  @override
  void dispose() {
    _situationController.dispose();
    _difficultyController.dispose();
    _thoughtsController.dispose();
    _triggersController.dispose();
    _needController.dispose();
    _goalController.dispose();
    _summaryController.dispose();
    super.dispose();
  }

  String _formatDate(DateTime? date) {
    if (date == null) return 'Aún sin definir';
    return '${date.day} de ${_monthsEs[date.month - 1]} de ${date.year}';
  }

  Future<void> _saveContext() async {
    FocusScope.of(context).unfocus();
    final auth = context.read<AuthProvider>();
    final ok = await auth.updateContext({
      'situation': _situationController.text.trim(),
      'main_difficulty': _difficultyController.text.trim(),
      'recurring_thoughts': _thoughtsController.text.trim(),
      'triggers': _triggersController.text.trim(),
      'emotional_need': _needController.text.trim(),
      'goal': _goalController.text.trim(),
      'ai_summary': _summaryController.text.trim(),
    });

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Tu ficha de contexto se actualizó.'
              : (auth.errorMessage ?? 'No pudimos guardar los cambios.'),
        ),
        backgroundColor: ok ? AppColors.onSurface : AppColors.error,
      ),
    );
  }

  Future<void> _logout() async {
    context.read<HomeProvider>().reset();
    context.read<ChatProvider>().reset();
    context.read<CommunityProvider>().reset();
    await context.read<AuthProvider>().logout();
  }

  Future<void> _confirmDeleteAccount() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar cuenta definitivamente'),
        content: const Text(
          'Esta acción borrará tu cuenta, tu historia cifrada, tus conversaciones y publicaciones de forma permanente. ¿Deseas continuar?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Sí, eliminar'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    final auth = context.read<AuthProvider>();
    context.read<HomeProvider>().reset();
    context.read<ChatProvider>().reset();
    context.read<CommunityProvider>().reset();
    final ok = await auth.deleteAccount();
    if (!mounted) return;
    if (!ok && auth.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(auth.errorMessage!),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.user;
    final textTheme = Theme.of(context).textTheme;

    if (!_hydrated && auth.userContext != null) {
      _syncControllers();
    }

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.primary,
          onRefresh: () async {
            await auth.refreshMe();
            await auth.loadContext(force: true);
            if (mounted) _syncControllers();
          },
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(AppSpacing.pageMargin),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Mi perfil', style: textTheme.headlineLarge),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Gestiona tu información personal, tu contexto emocional y tu privacidad.',
                  style: textTheme.bodyMedium?.copyWith(
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),

                // User Summary Card
                AppCard(
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 28,
                        backgroundColor: AppColors.primaryContainer,
                        child: Text(
                          user?.firstName.substring(0, 1).toUpperCase() ?? 'V',
                          style: textTheme.headlineMedium?.copyWith(
                            color: AppColors.onPrimaryContainer,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.lg),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              user?.name ?? 'Usuario',
                              style: textTheme.titleMedium,
                            ),
                            Text(
                              user?.email ?? '',
                              style: textTheme.bodyMedium?.copyWith(
                                color: AppColors.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 8,
                              runSpacing: 4,
                              children: [
                                _MiniInfoPill(
                                  text:
                                      'Día ${(user?.daysSinceStart ?? 1).clamp(1, 9999)}',
                                ),
                                if (user?.age != null)
                                  _MiniInfoPill(text: '${user!.age} años'),
                                if (user?.breakupTimeframe != null)
                                  _MiniInfoPill(
                                    text: AppConstants.breakupLabel(
                                      user!.breakupTimeframe,
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: AppSpacing.lg),

                // Journey Start Date Card ("Mi Día 1")
                AppCard(
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  semanticsId: 'btn_edit_start_date',
                  semanticsLabel: 'Cambiar fecha de inicio Mi Día 1',
                  onTap: () => context.push('/profile/start-date'),
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: const BoxDecoration(
                          color: AppColors.primaryContainer,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.event_available_rounded,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Mi Día 1', style: textTheme.titleMedium),
                            const SizedBox(height: 2),
                            Text(
                              _formatDate(user?.journeyStartDate),
                              style: textTheme.bodyMedium?.copyWith(
                                color: AppColors.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.chevron_right_rounded,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: AppSpacing.lg),

                // Editable Emotional Context Card
                AppCard(
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.lock_outline_rounded,
                            color: AppColors.primary,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Mi ficha de contexto emocional',
                              style: textTheme.titleMedium,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Estos datos privados están cifrados y guían tus mensajes diarios y el chat de apoyo.',
                        style: textTheme.bodyMedium?.copyWith(
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      if (auth.isContextLoading)
                        const Center(
                          child: Padding(
                            padding: EdgeInsets.all(16),
                            child: CircularProgressIndicator(
                              color: AppColors.primary,
                            ),
                          ),
                        )
                      else if (auth.userContext == null)
                        Text(
                          'Aún no tienes una ficha de contexto registrada.',
                          style: textTheme.bodyMedium?.copyWith(
                            color: AppColors.onSurfaceVariant,
                          ),
                        )
                      else ...[
                        _ContextField(
                          label: 'Situación actual',
                          controller: _situationController,
                          semanticsId: 'input_context_situation',
                        ),
                        _ContextField(
                          label: 'Dificultad principal',
                          controller: _difficultyController,
                          semanticsId: 'input_context_difficulty',
                        ),
                        _ContextField(
                          label: 'Pensamientos recurrentes',
                          controller: _thoughtsController,
                          semanticsId: 'input_context_thoughts',
                        ),
                        _ContextField(
                          label: 'Detonantes (triggers)',
                          controller: _triggersController,
                          semanticsId: 'input_context_triggers',
                        ),
                        _ContextField(
                          label: 'Necesidad emocional',
                          controller: _needController,
                          semanticsId: 'input_context_need',
                        ),
                        _ContextField(
                          label: 'Mi objetivo',
                          controller: _goalController,
                          semanticsId: 'input_context_goal',
                        ),
                        _ContextField(
                          label: 'Resumen de acompañamiento',
                          controller: _summaryController,
                          semanticsId: 'input_context_summary',
                          maxLines: 3,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        AppButton(
                          label: 'Guardar cambios',
                          semanticsId: 'btn_save_context',
                          isLoading: auth.isLoading,
                          onPressed: _saveContext,
                        ),
                      ],
                    ],
                  ),
                ),

                const SizedBox(height: AppSpacing.xl),

                // Session & Account Danger Actions
                AppButton(
                  label: 'Cerrar sesión',
                  variant: AppButtonVariant.secondary,
                  semanticsId: 'btn_logout',
                  leading: const Icon(Icons.logout_rounded, size: 20),
                  onPressed: auth.isLoading ? null : _logout,
                ),
                const SizedBox(height: AppSpacing.md),
                AppButton(
                  label: 'Eliminar cuenta',
                  variant: AppButtonVariant.danger,
                  semanticsId: 'btn_delete_account',
                  leading: const Icon(Icons.delete_forever_rounded, size: 20),
                  onPressed: auth.isLoading ? null : _confirmDeleteAccount,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MiniInfoPill extends StatelessWidget {
  const _MiniInfoPill({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.surfaceLow,
        borderRadius: BorderRadius.circular(AppRadii.pill),
      ),
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: AppColors.onTertiaryContainer,
        ),
      ),
    );
  }
}

class _ContextField extends StatelessWidget {
  const _ContextField({
    required this.label,
    required this.controller,
    required this.semanticsId,
    this.maxLines = 2,
  });

  final String label;
  final TextEditingController controller;
  final String semanticsId;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.labelMedium),
          const SizedBox(height: 6),
          Semantics(
            identifier: semanticsId,
            label: label,
            textField: true,
            child: TextField(
              controller: controller,
              minLines: 1,
              maxLines: maxLines,
            ),
          ),
        ],
      ),
    );
  }
}
