import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../models/user_context.dart';
import '../../providers/auth_provider.dart';
import '../../providers/challenges_provider.dart';
import '../../providers/chat_provider.dart';
import '../../providers/community_provider.dart';
import '../../providers/home_provider.dart';
import '../../providers/inspiration_provider.dart';
import '../../providers/story_provider.dart';
import '../../providers/unsent_letter_provider.dart';
import '../../services/haptics_service.dart';
import '../../services/notification_service.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_gradient_background.dart';
import '../sos/unsent_letter_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, this.autoLoad = true});

  final bool autoLoad;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _contextController = TextEditingController();
  bool _hydrated = false;
  ReminderSettings _reminderSettings = const ReminderSettings();
  bool _updatingReminder = false;
  bool _hapticsEnabled = HapticsService.instance.isEnabled;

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
    if (widget.autoLoad) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!mounted) return;
        final auth = context.read<AuthProvider>();
        await auth.loadContext();
        if (mounted) {
          _syncControllers();
        }
        final savedReminder = await NotificationService.instance.loadSettings();
        final savedHaptics = await HapticsService.instance.load();
        if (mounted) {
          setState(() {
            _reminderSettings = savedReminder;
            _hapticsEnabled = savedHaptics;
          });
        }
      });
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _syncControllers();
        }
      });
    }
  }

  Future<void> _toggleHaptics(bool enabled) async {
    setState(() => _hapticsEnabled = enabled);
    await HapticsService.instance.setEnabled(enabled);
  }

  Future<void> _toggleDailyReminder(bool enabled) async {
    if (_updatingReminder) return;
    setState(() => _updatingReminder = true);

    if (enabled) {
      final result = await NotificationService.instance.scheduleDailyReminder(
        hour: _reminderSettings.hour,
        minute: _reminderSettings.minute,
      );
      if (!mounted) return;
      setState(() {
        _updatingReminder = false;
        if (result.isSuccess) {
          _reminderSettings = _reminderSettings.copyWith(enabled: true);
        }
      });
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              result.isSuccess
                  ? 'Recordatorio diario programado para las ${_reminderSettings.formattedTime}.'
                  : (result.errorMessage ??
                        'No se pudo activar el recordatorio. Intenta nuevamente.'),
            ),
            backgroundColor: result.isSuccess
                ? AppColors.onSurface
                : AppColors.error,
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
      final result = await NotificationService.instance.scheduleDailyReminder(
        hour: updated.hour,
        minute: updated.minute,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              result.isSuccess
                  ? 'Hora actualizada a las ${updated.formattedTime}.'
                  : (result.errorMessage ??
                        'No se pudo reprogramar la notificación.'),
            ),
            backgroundColor: result.isSuccess
                ? AppColors.onSurface
                : AppColors.error,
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
    _contextController.text = ctx.rawStory ?? '';
    _hydrated = true;
  }

  @override
  void dispose() {
    _contextController.dispose();
    super.dispose();
  }

  String _formatDate(DateTime? date) {
    if (date == null) return 'Aún sin definir';
    return '${date.day} de ${_monthsEs[date.month - 1]} de ${date.year}';
  }

  Future<void> _saveContext() async {
    FocusScope.of(context).unfocus();
    final rawStory = _contextController.text.trim();
    if (rawStory.length < 15) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text(
              'Cuéntanos un poco más (al menos 15 caracteres) para registrar tu nueva etapa.',
            ),
            backgroundColor: AppColors.error,
          ),
        );
      return;
    }

    final auth = context.read<AuthProvider>();
    var force = false;

    if (!auth.canUpdateContextRecommended &&
        auth.daysUntilNextContextUpdate > 0) {
      final days = auth.daysUntilNextContextUpdate;
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('¿Registrar nueva etapa hoy?'),
          content: Text(
            'Recomendamos actualizar cada 30 días (te faltan $days ${days == 1 ? 'día' : 'días'}) para notar mejor tu evolución. Si hoy sentiste un cambio importante, puedes guardarlo ahora: tu etapa anterior se archivará en tu historial sin perderse.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Esperar'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Sí, actualizar hoy'),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
      force = true;
    }

    final ok = await auth.updateContext(rawStory: rawStory, force: force);

    if (!mounted) return;
    if (ok) {
      HapticsService.instance.mediumImpact();
      _syncControllers();
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            ok
                ? 'Tu nueva etapa se guardó y la anterior quedó en tu historial.'
                : (auth.errorMessage ?? 'No pudimos guardar tu nueva etapa.'),
          ),
          backgroundColor: ok ? AppColors.onSurface : AppColors.error,
        ),
      );
  }

  String? _resolveAvatarUrl(String? rawUrl) {
    final trimmed = (rawUrl ?? '').trim();
    if (trimmed.isEmpty) return null;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return trimmed
          .replaceFirst('http://127.0.0.1:8000', 'http://10.0.2.2:8000')
          .replaceFirst('http://localhost:8000', 'http://10.0.2.2:8000');
    }
    return trimmed;
  }

  Future<void> _openAvatarPicker() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        final textTheme = Theme.of(sheetCtx).textTheme;
        return Container(
          decoration: const BoxDecoration(
            gradient: AppTheme.sheetGradient,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(AppRadii.xl),
            ),
          ),
          padding: EdgeInsets.fromLTRB(
            AppSpacing.pageMargin,
            AppSpacing.md,
            AppSpacing.pageMargin,
            MediaQuery.of(sheetCtx).padding.bottom + AppSpacing.lg,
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
              Text('Cambiar foto de perfil', style: textTheme.headlineMedium),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Elige una imagen de tu galería o toma una foto nueva.',
                style: textTheme.bodyMedium?.copyWith(
                  color: AppColors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Semantics(
                identifier: 'btn_pick_avatar_gallery',
                label: 'Elegir foto de la galería',
                button: true,
                child: AppCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  onTap: () => Navigator.of(sheetCtx).pop(ImageSource.gallery),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.photo_library_outlined,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 12),
                      Text(
                        'Elegir de la galería',
                        style: textTheme.titleMedium,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Semantics(
                identifier: 'btn_pick_avatar_camera',
                label: 'Tomar una foto',
                button: true,
                child: AppCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  onTap: () => Navigator.of(sheetCtx).pop(ImageSource.camera),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.photo_camera_outlined,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 12),
                      Text('Tomar una foto', style: textTheme.titleMedium),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );

    if (source == null || !mounted) return;

    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: source,
        maxWidth: 800,
        maxHeight: 800,
        imageQuality: 85,
      );
      if (picked == null || !mounted) return;

      final bytes = await picked.readAsBytes();
      if (!mounted) return;

      final filename = picked.name.trim().isNotEmpty
          ? picked.name.trim()
          : 'avatar.jpg';
      final auth = context.read<AuthProvider>();
      final ok = await auth.uploadAvatar(bytes: bytes, filename: filename);
      if (!mounted) return;
      if (ok) {
        HapticsService.instance.mediumImpact();
      }

      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              ok
                  ? 'Tu foto de perfil se actualizó.'
                  : (auth.errorMessage ??
                        'No pudimos subir tu foto de perfil.'),
            ),
            backgroundColor: ok ? AppColors.onSurface : AppColors.error,
          ),
        );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text(
              'No pudimos acceder a tu galería o cámara en este dispositivo.',
            ),
            backgroundColor: AppColors.error,
          ),
        );
    }
  }

  Future<void> _logout() async {
    context.read<HomeProvider>().reset();
    context.read<ChallengesProvider>().reset();
    context.read<ChatProvider>().reset();
    context.read<CommunityProvider>().reset();
    context.read<InspirationProvider>().reset();
    context.read<StoryProvider>().reset();
    context.read<UnsentLetterProvider>().reset();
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
    final deletedUserId = auth.user?.id;
    context.read<HomeProvider>().reset();
    context.read<ChallengesProvider>().reset();
    context.read<ChatProvider>().reset();
    context.read<CommunityProvider>().reset();
    context.read<InspirationProvider>().reset();
    context.read<StoryProvider>().reset();
    await context.read<UnsentLetterProvider>().clearUserLetters(
      userId: deletedUserId,
    );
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
                              Semantics(
                                identifier: 'btn_upload_avatar',
                                label: 'Cambiar foto de perfil',
                                button: true,
                                child: GestureDetector(
                                  onTap: auth.isUploadingAvatar
                                      ? null
                                      : _openAvatarPicker,
                                  child: Stack(
                                    clipBehavior: Clip.none,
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
                                        child: _ProfileAvatarCircle(
                                          avatarUrl: _resolveAvatarUrl(
                                            user?.avatarUrl,
                                          ),
                                          initial:
                                              (user?.firstName.isNotEmpty ??
                                                  false)
                                              ? user!.firstName
                                                    .substring(0, 1)
                                                    .toUpperCase()
                                              : 'V',
                                          isUploading: auth.isUploadingAvatar,
                                        ),
                                      ),
                                      Positioned(
                                        right: -2,
                                        bottom: -2,
                                        child: Container(
                                          width: 24,
                                          height: 24,
                                          decoration: BoxDecoration(
                                            color: AppColors.accentLime,
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                              color: AppColors.primary,
                                              width: 2,
                                            ),
                                          ),
                                          child: const Icon(
                                            Icons.camera_alt_rounded,
                                            size: 13,
                                            color: AppColors.onAccentLime,
                                          ),
                                        ),
                                      ),
                                    ],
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

                      // Soft Haptics Preference Card
                      AppCard(
                        padding: const EdgeInsets.all(AppSpacing.xl),
                        semanticsId: 'card_haptics_settings',
                        semanticsLabel: 'Vibración suave',
                        child: Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: AppColors.primaryContainer,
                                borderRadius: BorderRadius.circular(
                                  AppRadii.regular,
                                ),
                              ),
                              child: const Icon(
                                Icons.vibration_rounded,
                                color: AppColors.primary,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Vibración suave',
                                    style: textTheme.titleMedium,
                                  ),
                                  Text(
                                    _hapticsEnabled
                                        ? 'Pulsos táctiles al interactuar con retos, botones y respiración'
                                        : 'Desactivada en toda la app',
                                    style: textTheme.bodyMedium?.copyWith(
                                      color: AppColors.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Semantics(
                              identifier: 'switch_haptics_enabled',
                              label: 'Activar vibración suave',
                              toggled: _hapticsEnabled,
                              child: Switch(
                                value: _hapticsEnabled,
                                activeThumbColor: AppColors.onPrimary,
                                activeTrackColor: AppColors.primary,
                                onChanged: _toggleHaptics,
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: AppSpacing.lg),

                      // Private Unsent Letter Access Card
                      AppCard(
                        padding: const EdgeInsets.all(AppSpacing.xl),
                        semanticsId: 'card_profile_unsent_letter',
                        semanticsLabel: 'Carta que no se envía',
                        onTap: () {
                          HapticsService.instance.lightImpact();
                          final router = GoRouter.maybeOf(context);
                          if (router != null) {
                            router.push('/home/unsent-letter');
                          } else {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => const UnsentLetterScreen(),
                              ),
                            );
                          }
                        },
                        child: Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: AppColors.softPeach,
                                borderRadius: BorderRadius.circular(
                                  AppRadii.regular,
                                ),
                              ),
                              child: const Icon(
                                Icons.mail_outline_rounded,
                                color: AppColors.onSecondary,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Carta que no se envía',
                                    style: textTheme.titleMedium,
                                  ),
                                  Text(
                                    'Espacio privado en este teléfono · Nunca se envía',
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

                      // Simplified Emotional Context Card ("Mi contexto actual") + History Accordion
                      AppCard(
                        padding: const EdgeInsets.all(AppSpacing.xl),
                        semanticsId: 'card_emotional_context',
                        semanticsLabel: 'Mi contexto actual',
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
                                        'Mi contexto actual',
                                        style: textTheme.titleMedium,
                                      ),
                                      Text(
                                        'Privado y cifrado · guía tu acompañante IA',
                                        style: textTheme.labelSmall?.copyWith(
                                          color: AppColors.onSurfaceVariant,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (auth.userContext != null)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.primaryContainer,
                                      borderRadius: BorderRadius.circular(
                                        AppRadii.pill,
                                      ),
                                    ),
                                    child: Text(
                                      'Etapa v${auth.userContext!.versionNumber}',
                                      style: textTheme.labelSmall?.copyWith(
                                        color: AppColors.onPrimaryContainer,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.md),
                            if (!auth.canUpdateContextRecommended &&
                                auth.daysUntilNextContextUpdate > 0)
                              Semantics(
                                identifier: 'banner_context_recommendation',
                                label:
                                    'Recomendamos actualizar cada 30 días — te faltan ${auth.daysUntilNextContextUpdate} días',
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.primaryContainer
                                        .withValues(alpha: 0.6),
                                    borderRadius: BorderRadius.circular(
                                      AppRadii.regular,
                                    ),
                                  ),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Padding(
                                        padding: EdgeInsets.only(top: 1),
                                        child: Icon(
                                          Icons.event_repeat_rounded,
                                          size: 18,
                                          color: AppColors.primary,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          'Recomendamos actualizar cada 30 días — te faltan ${auth.daysUntilNextContextUpdate} ${auth.daysUntilNextContextUpdate == 1 ? 'día' : 'días'}. Si sentiste un cambio importante, igual puedes registrar una nueva etapa hoy.',
                                          style: textTheme.bodyMedium?.copyWith(
                                            fontSize: 13,
                                            color:
                                                AppColors.onTertiaryContainer,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              )
                            else
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.softMint,
                                  borderRadius: BorderRadius.circular(
                                    AppRadii.regular,
                                  ),
                                ),
                                child: Text(
                                  'Ya puedes registrar cómo te encuentras en esta nueva etapa. Tu etapa anterior quedará guardada en el historial.',
                                  style: textTheme.bodyMedium?.copyWith(
                                    fontSize: 13,
                                    color: AppColors.onAccentLime,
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
                            else if (auth.userContext == null &&
                                auth.errorMessage != null)
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Text(
                                    auth.errorMessage!,
                                    style: textTheme.bodyMedium?.copyWith(
                                      color: AppColors.error,
                                    ),
                                  ),
                                  const SizedBox(height: AppSpacing.md),
                                  AppButton(
                                    label: 'Reintentar cargar contexto',
                                    variant: AppButtonVariant.secondary,
                                    semanticsId: 'btn_retry_load_context',
                                    onPressed: () async {
                                      await auth.loadContext(force: true);
                                      if (mounted) _syncControllers();
                                    },
                                  ),
                                ],
                              )
                            else if (auth.userContext == null)
                              Text(
                                'Aún no tienes un contexto emocional registrado.',
                                style: textTheme.bodyMedium?.copyWith(
                                  color: AppColors.onSurfaceVariant,
                                ),
                              )
                            else ...[
                              Semantics(
                                identifier: 'input_context_general',
                                label: 'Mi contexto actual',
                                textField: true,
                                child: TextField(
                                  controller: _contextController,
                                  minLines: 5,
                                  maxLines: 8,
                                  decoration: const InputDecoration(
                                    hintText:
                                        'Cuéntanos cómo te sientes en esta etapa, qué ha cambiado desde antes y qué necesitas cuidar hoy...',
                                    alignLabelWithHint: true,
                                  ),
                                ),
                              ),
                              if (auth.userContext?.aiSummary != null &&
                                  auth.userContext!.aiSummary!
                                      .trim()
                                      .isNotEmpty) ...[
                                const SizedBox(height: AppSpacing.md),
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: AppColors.surfaceLow,
                                    borderRadius: BorderRadius.circular(
                                      AppRadii.regular,
                                    ),
                                    border: Border.all(
                                      color: AppColors.outlineVariant,
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          const Icon(
                                            Icons.auto_awesome_rounded,
                                            size: 15,
                                            color: AppColors.primary,
                                          ),
                                          const SizedBox(width: 6),
                                          Text(
                                            'Resumen interno para tu IA',
                                            style: textTheme.labelSmall
                                                ?.copyWith(
                                                  color: AppColors.primary,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        auth.userContext!.aiSummary!.trim(),
                                        style: textTheme.bodyMedium?.copyWith(
                                          fontSize: 13,
                                          color: AppColors.onSurfaceVariant,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                              const SizedBox(height: AppSpacing.lg),
                              AppButton(
                                label: 'Actualizar mi etapa',
                                semanticsId: 'btn_update_context_stage',
                                isLoading: auth.isLoading,
                                onPressed: _saveContext,
                              ),
                            ],
                          ],
                        ),
                      ),

                      if (auth.contextHistory.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.lg),
                        _ContextHistoryAccordion(
                          history: auth.contextHistory,
                          formatDate: _formatDate,
                        ),
                      ],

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

class _ProfileAvatarCircle extends StatelessWidget {
  const _ProfileAvatarCircle({
    required this.avatarUrl,
    required this.initial,
    required this.isUploading,
  });

  final String? avatarUrl;
  final String initial;
  final bool isUploading;

  @override
  Widget build(BuildContext context) {
    final fallback = Center(
      child: Text(
        initial,
        style: Theme.of(
          context,
        ).textTheme.headlineMedium?.copyWith(color: AppColors.primary),
      ),
    );

    return ClipOval(
      child: Container(
        width: 56,
        height: 56,
        color: AppColors.surfaceLowest,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (avatarUrl != null && avatarUrl!.isNotEmpty)
              Image.network(
                avatarUrl!,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => fallback,
              )
            else
              fallback,
            if (isUploading)
              Container(
                color: Colors.black.withValues(alpha: 0.35),
                alignment: Alignment.center,
                child: const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.2,
                    color: AppColors.accentLime,
                  ),
                ),
              ),
          ],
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

class _ContextHistoryAccordion extends StatelessWidget {
  const _ContextHistoryAccordion({
    required this.history,
    required this.formatDate,
  });

  final List<UserContextModel> history;
  final String Function(DateTime?) formatDate;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Semantics(
      identifier: 'accordion_context_history',
      label: 'Etapas anteriores de tu proceso',
      child: AppCard(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: Theme(
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            tilePadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 4,
            ),
            childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            leading: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: AppColors.primaryContainer,
                borderRadius: BorderRadius.circular(AppRadii.sm),
              ),
              child: const Icon(
                Icons.history_rounded,
                color: AppColors.primary,
                size: 20,
              ),
            ),
            title: Text('Etapas anteriores', style: textTheme.titleMedium),
            subtitle: Text(
              '${history.length} ${history.length == 1 ? 'etapa guardada' : 'etapas guardadas'} (solo lectura)',
              style: textTheme.labelSmall?.copyWith(
                color: AppColors.onSurfaceVariant,
              ),
            ),
            children: history.map((item) {
              final dateLabel = formatDate(item.createdAt ?? item.archivedAt);
              return Semantics(
                identifier: 'history_context_v${item.versionNumber}',
                label: 'Etapa versión ${item.versionNumber} del $dateLabel',
                child: Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(top: AppSpacing.sm),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceLow,
                    borderRadius: BorderRadius.circular(AppRadii.regular),
                    border: Border.all(color: AppColors.outlineVariant),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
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
                              'Etapa v${item.versionNumber}',
                              style: textTheme.labelSmall?.copyWith(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Text(
                            dateLabel,
                            style: textTheme.labelSmall?.copyWith(
                              color: AppColors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                      if (item.aiSummary != null &&
                          item.aiSummary!.trim().isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          item.aiSummary!.trim(),
                          style: textTheme.bodyMedium?.copyWith(
                            color: AppColors.onSurface,
                            fontWeight: FontWeight.w600,
                            height: 1.4,
                          ),
                        ),
                      ],
                      if (item.rawStory != null &&
                          item.rawStory!.trim().isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          item.rawStory!.trim(),
                          style: textTheme.bodyMedium?.copyWith(
                            color: AppColors.onSurfaceVariant,
                            height: 1.45,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ),
    );
  }
}
