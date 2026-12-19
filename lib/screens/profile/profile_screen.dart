import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../providers/auth_provider.dart';
import '../../providers/chat_provider.dart';
import '../../providers/community_provider.dart';
import '../../providers/home_provider.dart';
import '../../providers/inspiration_provider.dart';
import '../../providers/story_provider.dart';
import '../../services/notification_service.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_gradient_background.dart';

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
  ReminderSettings _reminderSettings = const ReminderSettings();
  bool _updatingReminder = false;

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
      final savedReminder = await NotificationService.instance.loadSettings();
      if (mounted) {
        setState(() => _reminderSettings = savedReminder);
      }
    });
  }

  Future<void> _toggleDailyReminder(bool enabled) async {
    if (_updatingReminder) return;
    setState(() => _updatingReminder = true);

    if (enabled) {
      final ok = await NotificationService.instance.scheduleDailyReminder(
        hour: _reminderSettings.hour,
        minute: _reminderSettings.minute,
      );
      if (!mounted) return;
      setState(() {
        _updatingReminder = false;
        if (ok) {
          _reminderSettings = _reminderSettings.copyWith(enabled: true);
        }
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ok
                ? 'Recordatorio diario programado para las ${_reminderSettings.formattedTime}.'
                : 'No se pudo activar el recordatorio. Verifica los permisos de notificación.',
          ),
          backgroundColor: ok ? AppColors.onSurface : AppColors.error,
        ),
      );
    } else {
      await NotificationService.instance.cancelDailyReminder(
        keepHour: _reminderSettings.hour,
        keepMinute: _reminderSettings.minute,
      );
      if (!mounted) return;
      setState(() {
        _updatingReminder = false;
        _reminderSettings = _reminderSettings.copyWith(enabled: false);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Recordatorio diario desactivado.')),
      );
    }
  }

  Future<void> _pickReminderTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: _reminderSettings.hour,
        minute: _reminderSettings.minute,
      ),
      helpText: 'Hora del recordatorio diario',
    );
    if (picked == null || !mounted) return;

    final updated = _reminderSettings.copyWith(
      hour: picked.hour,
      minute: picked.minute,
    );
    setState(() => _reminderSettings = updated);

    if (updated.enabled) {
      final ok = await NotificationService.instance.scheduleDailyReminder(
        hour: updated.hour,
        minute: updated.minute,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ok
                ? 'Hora actualizada a las ${updated.formattedTime}.'
                : 'No se pudo reprogramar la notificación.',
          ),
          backgroundColor: ok ? AppColors.onSurface : AppColors.error,
        ),
      );
    } else {
      await NotificationService.instance.cancelDailyReminder(
        keepHour: updated.hour,
        keepMinute: updated.minute,
      );
    }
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
    context.read<InspirationProvider>().reset();
    context.read<StoryProvider>().reset();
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
    context.read<InspirationProvider>().reset();
    context.read<StoryProvider>().reset();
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

    final daysUntil = user?.daysUntilStart ?? 0;
    final dayNumber = (user?.daysSinceStart ?? 1).clamp(1, 9999);
    final statusBadgeText = daysUntil > 0 ? 'Empieza pronto' : 'Día $dayNumber';
    final dayOneHint = daysUntil > 0
        ? 'Empieza en $daysUntil ${daysUntil == 1 ? 'día' : 'días'} · ${_formatDate(user?.journeyStartDate)}'
        : _formatDate(user?.journeyStartDate);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.lightStatusBar,
      child: AppGradientBackground(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: RefreshIndicator(
          color: AppColors.primary,
          onRefresh: () async {
            await auth.refreshMe();
            await auth.loadContext(force: true);
            if (mounted) _syncControllers();
          },
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Curved Indigo -> Lavender Gradient Header
                Container(
                  width: double.infinity,
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [AppColors.primary, AppColors.tertiary],
                    ),
                    borderRadius: BorderRadius.vertical(
                      bottom: Radius.circular(AppRadii.header),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.softShadow,
                        blurRadius: 18,
                        offset: Offset(0, 6),
                      ),
                    ],
                  ),
                  child: SafeArea(
                    bottom: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.pageMargin,
                        AppSpacing.lg,
                        AppSpacing.pageMargin,
                        AppSpacing.section,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Mi perfil',
                                style: textTheme.headlineLarge?.copyWith(
                                  color: AppColors.onPrimary,
                                ),
                              ),
                              Semantics(
                                identifier: 'badge_profile_day',
                                label: statusBadgeText,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.surfaceLowest,
                                    borderRadius: BorderRadius.circular(
                                      AppRadii.pill,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Container(
                                        width: 8,
                                        height: 8,
                                        decoration: const BoxDecoration(
                                          color: AppColors.accentLime,
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        statusBadgeText,
                                        style: textTheme.labelSmall?.copyWith(
                                          color: AppColors.onPrimaryContainer,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(3),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: AppColors.accentLime,
                                    width: 2.5,
                                  ),
                                ),
                                child: CircleAvatar(
                                  radius: 28,
                                  backgroundColor: AppColors.surfaceLowest,
                                  child: Text(
                                    user?.firstName
                                            .substring(0, 1)
                                            .toUpperCase() ??
                                        'V',
                                    style: textTheme.headlineMedium?.copyWith(
                                      color: AppColors.primary,
                                    ),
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
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: textTheme.titleMedium?.copyWith(
                                        color: AppColors.onPrimary,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      user?.email ?? '',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: textTheme.bodyMedium?.copyWith(
                                        color: AppColors.onPrimary.withValues(
                                          alpha: 0.88,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 4,
                                      children: [
                                        if (user?.age != null)
                                          _HeaderInfoPill(
                                            text: '${user!.age} años',
                                          ),
                                        if (user?.breakupTimeframe != null)
                                          _HeaderInfoPill(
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
                        ],
                      ),
                    ),
                  ),
                ),

                // Content sections on warm cream surface
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.pageMargin),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Journey Start Date Card ("Mi Día 1") with lavender accent
                      AppCard(
                        padding: const EdgeInsets.all(AppSpacing.xl),
                        semanticsId: 'btn_edit_start_date',
                        semanticsLabel: 'Cambiar fecha de inicio Mi Día 1',
                        onTap: () => context.push('/profile/start-date'),
                        child: Row(
                          children: [
                            Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color: AppColors.primaryContainer,
                                borderRadius: BorderRadius.circular(
                                  AppRadii.regular,
                                ),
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
                                  Row(
                                    children: [
                                      Text(
                                        'Mi Día 1',
                                        style: textTheme.titleMedium,
                                      ),
                                      const SizedBox(width: 8),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: daysUntil > 0
                                              ? AppColors.softPeach
                                              : AppColors.primaryContainer,
                                          borderRadius: BorderRadius.circular(
                                            AppRadii.pill,
                                          ),
                                        ),
                                        child: Text(
                                          daysUntil > 0
                                              ? 'En $daysUntil d'
                                              : 'Día $dayNumber',
                                          style: textTheme.labelSmall?.copyWith(
                                            color: daysUntil > 0
                                                ? AppColors.onSecondary
                                                : AppColors.onPrimaryContainer,
                                            fontSize: 11,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    dayOneHint,
                                    style: textTheme.bodyMedium?.copyWith(
                                      color: AppColors.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(
                              Icons.chevron_right_rounded,
                              color: AppColors.primary,
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: AppSpacing.lg),

                      // Daily Reminder Card (local notifications)
                      AppCard(
                        padding: const EdgeInsets.all(AppSpacing.xl),
                        semanticsId: 'card_daily_reminder',
                        semanticsLabel: 'Recordatorio diario',
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    color: AppColors.softMint,
                                    borderRadius: BorderRadius.circular(
                                      AppRadii.regular,
                                    ),
                                  ),
                                  child: const Icon(
                                    Icons.notifications_active_outlined,
                                    color: AppColors.onAccentLime,
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.md),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Recordatorio diario',
                                        style: textTheme.titleMedium,
                                      ),
                                      Text(
                                        _reminderSettings.enabled
                                            ? 'Activo todos los días a las ${_reminderSettings.formattedTime}'
                                            : 'Recibe un aviso suave para tu pausa diaria',
                                        style: textTheme.bodyMedium?.copyWith(
                                          color: AppColors.onSurfaceVariant,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Semantics(
                                  identifier: 'switch_daily_reminder',
                                  label: 'Activar recordatorio diario',
                                  toggled: _reminderSettings.enabled,
                                  child: Switch(
                                    value: _reminderSettings.enabled,
                                    activeThumbColor: AppColors.onPrimary,
                                    activeTrackColor: AppColors.primary,
                                    onChanged: _updatingReminder
                                        ? null
                                        : _toggleDailyReminder,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.md),
                            Semantics(
                              identifier: 'btn_select_reminder_time',
                              label:
                                  'Elegir hora del recordatorio: ${_reminderSettings.formattedTime}',
                              button: true,
                              child: Material(
                                color: AppColors.surfaceLow,
                                borderRadius: BorderRadius.circular(
                                  AppRadii.regular,
                                ),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(
                                    AppRadii.regular,
                                  ),
                                  onTap: _updatingReminder
                                      ? null
                                      : _pickReminderTime,
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 12,
                                    ),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Row(
                                          children: [
                                            const Icon(
                                              Icons.schedule_rounded,
                                              size: 18,
                                              color: AppColors.primary,
                                            ),
                                            const SizedBox(width: 8),
                                            Text(
                                              'Hora del recordatorio',
                                              style: textTheme.labelMedium
                                                  ?.copyWith(
                                                    color: AppColors
                                                        .onTertiaryContainer,
                                                  ),
                                            ),
                                          ],
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 5,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppColors.surfaceLowest,
                                            borderRadius: BorderRadius.circular(
                                              AppRadii.pill,
                                            ),
                                            border: Border.all(
                                              color: AppColors.outlineVariant,
                                            ),
                                          ),
                                          child: Text(
                                            _reminderSettings.formattedTime,
                                            style: AppTheme.monoStyle(
                                              color: AppColors.primary,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: AppSpacing.lg),

                      // Editable Emotional Context Card with soft peach & lavender accents
                      AppCard(
                        padding: const EdgeInsets.all(AppSpacing.xl),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 42,
                                  height: 42,
                                  decoration: BoxDecoration(
                                    color: AppColors.softPeach,
                                    borderRadius: BorderRadius.circular(
                                      AppRadii.sm,
                                    ),
                                  ),
                                  child: const Icon(
                                    Icons.lock_outline_rounded,
                                    color: AppColors.onSecondary,
                                    size: 20,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Mi ficha de contexto emocional',
                                        style: textTheme.titleMedium,
                                      ),
                                      Text(
                                        'Privada y cifrada para guiar tu IA',
                                        style: textTheme.labelSmall?.copyWith(
                                          color: AppColors.onSurfaceVariant,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.md),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primaryContainer.withValues(
                                  alpha: 0.55,
                                ),
                                borderRadius: BorderRadius.circular(
                                  AppRadii.regular,
                                ),
                              ),
                              child: Text(
                                'Puedes ajustar cualquier campo cuando cambien tus metas o detonantes.',
                                style: textTheme.bodyMedium?.copyWith(
                                  fontSize: 13,
                                  color: AppColors.onTertiaryContainer,
                                ),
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
                        leading: const Icon(
                          Icons.delete_forever_rounded,
                          size: 20,
                        ),
                        onPressed: auth.isLoading
                            ? null
                            : _confirmDeleteAccount,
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
    );
  }
}

class _HeaderInfoPill extends StatelessWidget {
  const _HeaderInfoPill({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.surfaceLowest.withValues(alpha: 0.22),
        borderRadius: BorderRadius.circular(AppRadii.pill),
      ),
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: AppColors.onPrimary,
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
