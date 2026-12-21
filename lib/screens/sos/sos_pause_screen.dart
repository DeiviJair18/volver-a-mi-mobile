import 'dart:async';

import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';
import '../../services/haptics_service.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_gradient_background.dart';
import '../../widgets/curved_gradient_header.dart';
import '../../widgets/mascot_widget.dart';
import 'unsent_letter_screen.dart';

class SosPauseScreen extends StatefulWidget {
  const SosPauseScreen({super.key, this.autoStartTimer = true});

  final bool autoStartTimer;

  @override
  State<SosPauseScreen> createState() => _SosPauseScreenState();
}

class _SosPauseScreenState extends State<SosPauseScreen> {
  static const int _phaseSeconds = 4; // 4s inhala, 4s sostén, 4s exhala

  int _step = 0; // 0: pausa, 1: recordatorios, 2: cierre
  int _selectedDurationSeconds = 60;
  int _elapsedSeconds = 0;
  bool _isRunning = false;
  Timer? _timer;

  late final List<String> _reminders;
  final Set<int> _selectedReminders = {0};

  @override
  void initState() {
    super.initState();
    _reminders = [
      '¿Esto me dará paz mañana?',
      '¿Estoy buscando respuesta o alivio?',
      'Puedo esperar hasta mañana y releer',
    ];
    if (widget.autoStartTimer) {
      _isRunning = true;
      _startTimer();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || !_isRunning) return;
      final previousPhase = _phaseIndex;
      var completedNow = false;
      var phaseChanged = false;

      setState(() {
        if (_elapsedSeconds < _selectedDurationSeconds) {
          _elapsedSeconds++;
          if (_elapsedSeconds >= _selectedDurationSeconds) {
            _isRunning = false;
            _timer?.cancel();
            completedNow = true;
          } else if (_phaseIndex != previousPhase) {
            phaseChanged = true;
          }
        } else {
          _isRunning = false;
          _timer?.cancel();
        }
      });

      if (completedNow) {
        HapticsService.instance.mediumImpact();
      } else if (phaseChanged) {
        HapticsService.instance.breathingPhasePulse();
      }
    });
  }

  int get _remainingSeconds =>
      (_selectedDurationSeconds - _elapsedSeconds).clamp(
        0,
        _selectedDurationSeconds,
      );

  int get _phaseIndex => (_elapsedSeconds ~/ _phaseSeconds) % 3;

  String get _phaseTitle {
    if (_remainingSeconds == 0) return 'Pausa completada · Bien hecho';
    if (!_isRunning) return 'Tómate tu tiempo para continuar';
    return switch (_phaseIndex) {
      0 => 'Inhala suavemente...',
      1 => 'Sostén el aire...',
      _ => 'Exhala despacio...',
    };
  }

  MascotMood get _mascotMood {
    if (_remainingSeconds == 0) return MascotMood.happy;
    if (!_isRunning) return MascotMood.calm;
    return switch (_phaseIndex) {
      0 => MascotMood.breathingIn,
      1 => MascotMood.calm,
      _ => MascotMood.breathingOut,
    };
  }

  double get _mascotScale {
    if (_remainingSeconds == 0) return 1.04;
    if (!_isRunning) return 1.0;
    return switch (_phaseIndex) {
      0 => 1.13,
      1 => 1.13,
      _ => 0.94,
    };
  }

  void _selectDuration(int seconds) {
    if (_selectedDurationSeconds == seconds) return;
    HapticsService.instance.selectionClick();
    setState(() {
      _selectedDurationSeconds = seconds;
      _elapsedSeconds = 0;
      _isRunning = widget.autoStartTimer;
    });
    if (_isRunning) {
      _startTimer();
    } else {
      _timer?.cancel();
    }
  }

  void _toggleTimer() {
    HapticsService.instance.lightImpact();
    setState(() {
      if (_remainingSeconds == 0) {
        _elapsedSeconds = 0;
        _isRunning = true;
        _startTimer();
      } else {
        _isRunning = !_isRunning;
        if (_isRunning) {
          _startTimer();
        } else {
          _timer?.cancel();
        }
      }
    });
  }

  void _goToStep(int nextStep) {
    HapticsService.instance.selectionClick();
    if (nextStep != 0) {
      _timer?.cancel();
      _isRunning = false;
    }
    setState(() => _step = nextStep.clamp(0, 2));
  }

  Future<void> _editReminder(int index) async {
    HapticsService.instance.selectionClick();
    final updated = await showDialog<String>(
      context: context,
      builder: (_) => _EditReminderDialog(initialText: _reminders[index]),
    );

    if (updated != null && updated.isNotEmpty && mounted) {
      HapticsService.instance.lightImpact();
      setState(() {
        _reminders[index] = updated;
        _selectedReminders.add(index);
      });
    }
  }

  void _finishCalmly() {
    HapticsService.instance.mediumImpact();
    final messenger = ScaffoldMessenger.maybeOf(context);
    messenger?.hideCurrentSnackBar();
    messenger?.showSnackBar(
      const SnackBar(
        content: Text(
          'Qué bien que te regalaste esta pausa. Un impulso que pasa es calma que ganas.',
        ),
      ),
    );

    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.go('/home');
    } else {
      Navigator.of(context).maybePop(true);
    }
  }

  void _openUnsentLetter() {
    HapticsService.instance.lightImpact();
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.push('/home/unsent-letter');
    } else {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => const UnsentLetterScreen(autoLoad: false),
        ),
      );
    }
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
            children: [
              CurvedGradientHeader(
                padding: const EdgeInsets.fromLTRB(16, 10, 20, 22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Semantics(
                          identifier: 'btn_sos_back',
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
                            'Pausa SOS',
                            style: textTheme.headlineLarge?.copyWith(
                              color: AppColors.onPrimary,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.accentLime,
                            borderRadius: BorderRadius.circular(AppRadii.pill),
                          ),
                          child: Text(
                            'Paso ${_step + 1} de 3',
                            style: textTheme.labelSmall?.copyWith(
                              color: AppColors.onAccentLime,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Padding(
                      padding: const EdgeInsets.only(left: 8),
                      child: Text(
                        'Antes de escribirle, date un momento para volver a ti.',
                        style: textTheme.bodyMedium?.copyWith(
                          color: AppColors.onPrimary.withValues(alpha: 0.92),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        _StepPill(
                          label: '1 · Respira',
                          active: _step == 0,
                          done: _step > 0,
                          semanticsId: 'tab_sos_step_1',
                          onTap: () => _goToStep(0),
                        ),
                        const SizedBox(width: 6),
                        _StepPill(
                          label: '2 · Recuerda',
                          active: _step == 1,
                          done: _step > 1,
                          semanticsId: 'tab_sos_step_2',
                          onTap: () => _goToStep(1),
                        ),
                        const SizedBox(width: 6),
                        _StepPill(
                          label: '3 · Decide',
                          active: _step == 2,
                          done: false,
                          semanticsId: 'tab_sos_step_3',
                          onTap: () => _goToStep(2),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.pageMargin,
                    AppSpacing.xl,
                    AppSpacing.pageMargin,
                    AppSpacing.section,
                  ),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 240),
                    child: switch (_step) {
                      0 => _buildStepOne(context),
                      1 => _buildStepTwo(context),
                      _ => _buildStepThree(context),
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStepOne(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final mins = (_remainingSeconds ~/ 60).toString().padLeft(2, '0');
    final secs = (_remainingSeconds % 60).toString().padLeft(2, '0');
    final progress = _selectedDurationSeconds == 0
        ? 1.0
        : (_elapsedSeconds / _selectedDurationSeconds).clamp(0.0, 1.0);

    return Column(
      key: const ValueKey('sos_step_1'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Duration Selector Chips (60s / 3 min)
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Semantics(
              identifier: 'chip_sos_duration_60',
              label: 'Pausa de 60 segundos',
              selected: _selectedDurationSeconds == 60,
              button: true,
              child: ChoiceChip(
                label: const Text('60 segundos'),
                selected: _selectedDurationSeconds == 60,
                showCheckmark: false,
                selectedColor: AppColors.primary,
                backgroundColor: AppColors.surfaceLowest,
                labelStyle: textTheme.labelMedium?.copyWith(
                  color: _selectedDurationSeconds == 60
                      ? AppColors.onPrimary
                      : AppColors.onSurface,
                  fontWeight: FontWeight.w700,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadii.pill),
                  side: BorderSide(
                    color: _selectedDurationSeconds == 60
                        ? AppColors.primary
                        : AppColors.outlineVariant,
                  ),
                ),
                onSelected: (_) => _selectDuration(60),
              ),
            ),
            const SizedBox(width: 10),
            Semantics(
              identifier: 'chip_sos_duration_180',
              label: 'Pausa de 3 minutos',
              selected: _selectedDurationSeconds == 180,
              button: true,
              child: ChoiceChip(
                label: const Text('3 minutos'),
                selected: _selectedDurationSeconds == 180,
                showCheckmark: false,
                selectedColor: AppColors.primary,
                backgroundColor: AppColors.surfaceLowest,
                labelStyle: textTheme.labelMedium?.copyWith(
                  color: _selectedDurationSeconds == 180
                      ? AppColors.onPrimary
                      : AppColors.onSurface,
                  fontWeight: FontWeight.w700,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadii.pill),
                  side: BorderSide(
                    color: _selectedDurationSeconds == 180
                        ? AppColors.primary
                        : AppColors.outlineVariant,
                  ),
                ),
                onSelected: (_) => _selectDuration(180),
              ),
            ),
          ],
        ),

        const SizedBox(height: AppSpacing.xl),

        AppCard(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xl,
            vertical: AppSpacing.section,
          ),
          borderRadius: AppRadii.xl,
          child: Column(
            children: [
              AnimatedScale(
                scale: _mascotScale,
                duration: const Duration(milliseconds: 1400),
                curve: Curves.easeInOut,
                child: MascotWidget(
                  variant: MascotVariant.transition,
                  mood: _mascotMood,
                  size: 132,
                  animate: false,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Semantics(
                identifier: 'label_sos_phase',
                label: _phaseTitle,
                child: Text(
                  _phaseTitle,
                  textAlign: TextAlign.center,
                  style: textTheme.headlineMedium?.copyWith(
                    color: AppColors.primary,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Semantics(
                identifier: 'label_sos_countdown',
                label: 'Tiempo restante $mins:$secs',
                child: Text(
                  '$mins:$secs',
                  style: AppTheme.monoStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                    color: AppColors.onSurface,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              ClipRRect(
                borderRadius: BorderRadius.circular(AppRadii.pill),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 7,
                  backgroundColor: AppColors.primaryContainer,
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    AppColors.primary,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Suelta el teléfono un instante · 4 s inhala · 4 s sostén · 4 s exhala',
                textAlign: TextAlign.center,
                style: textTheme.bodySmall?.copyWith(
                  color: AppColors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: AppSpacing.xl),

        AppButton(
          label: _remainingSeconds == 0
              ? 'Repetir pausa'
              : (_isRunning ? 'Pausar temporizador' : 'Reanudar pausa'),
          variant: AppButtonVariant.secondary,
          semanticsId: 'btn_sos_toggle_timer',
          onPressed: _toggleTimer,
        ),
        const SizedBox(height: AppSpacing.md),
        AppButton(
          label: 'Continuar con mis recordatorios',
          semanticsId: 'btn_sos_next_step1',
          onPressed: () => _goToStep(1),
        ),
      ],
    );
  }

  Widget _buildStepTwo(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      key: const ValueKey('sos_step_2'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Antes de enviar ese mensaje...',
          style: textTheme.headlineMedium,
        ),
        const SizedBox(height: 6),
        Text(
          'Toca las frases que más te ayuden hoy o edítalas con tus propias palabras.',
          style: textTheme.bodyMedium?.copyWith(
            color: AppColors.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        ...List.generate(_reminders.length, (index) {
          final text = _reminders[index];
          final selected = _selectedReminders.contains(index);
          return Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: Semantics(
              identifier: 'card_sos_reminder_$index',
              label: text,
              selected: selected,
              button: true,
              child: Material(
                color: selected
                    ? AppColors.primaryContainer.withValues(alpha: 0.72)
                    : AppColors.surfaceLowest,
                borderRadius: BorderRadius.circular(AppRadii.lg),
                child: InkWell(
                  borderRadius: BorderRadius.circular(AppRadii.lg),
                  onTap: () {
                    HapticsService.instance.selectionClick();
                    setState(() {
                      if (selected) {
                        _selectedReminders.remove(index);
                      } else {
                        _selectedReminders.add(index);
                      }
                    });
                  },
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(16, 16, 10, 16),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(AppRadii.lg),
                      border: Border.all(
                        color: selected
                            ? AppColors.primary
                            : AppColors.outlineVariant,
                        width: selected ? 1.5 : 1.0,
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: selected
                                ? AppColors.accentLime
                                : AppColors.surfaceLow,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: selected
                                  ? AppColors.onAccentLime
                                  : AppColors.outlineVariant,
                            ),
                          ),
                          child: Icon(
                            selected
                                ? Icons.check_rounded
                                : Icons.circle_outlined,
                            size: 16,
                            color: selected
                                ? AppColors.onAccentLime
                                : AppColors.outline,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            text,
                            style: textTheme.titleMedium?.copyWith(
                              color: AppColors.onSurface,
                              height: 1.35,
                            ),
                          ),
                        ),
                        Semantics(
                          identifier: 'btn_sos_edit_reminder_$index',
                          label: 'Editar recordatorio ${index + 1}',
                          button: true,
                          child: IconButton(
                            tooltip: 'Editar frase',
                            onPressed: () => _editReminder(index),
                            icon: const Icon(
                              Icons.edit_outlined,
                              size: 19,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        }),
        const SizedBox(height: AppSpacing.lg),
        Row(
          children: [
            Expanded(
              child: AppButton(
                label: 'Volver',
                variant: AppButtonVariant.secondary,
                semanticsId: 'btn_sos_prev_step2',
                onPressed: () => _goToStep(0),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: AppButton(
                label: 'Continuar',
                semanticsId: 'btn_sos_next_step2',
                onPressed: () => _goToStep(2),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStepThree(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      key: const ValueKey('sos_step_3'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCard(
          padding: const EdgeInsets.all(AppSpacing.section),
          borderRadius: AppRadii.xl,
          child: Column(
            children: [
              const MascotWidget(
                variant: MascotVariant.welcome,
                mood: MascotMood.calm,
                size: 92,
                animate: false,
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                'No tienes que actuar desde el impulso',
                textAlign: TextAlign.center,
                style: textTheme.headlineMedium,
              ),
              const SizedBox(height: 8),
              Text(
                'Ya pausaste y respiraste. Si todavía necesitas sacar lo que llevas dentro, puedes escribirlo en privado sin enviárselo a nadie.',
                textAlign: TextAlign.center,
                style: textTheme.bodyMedium?.copyWith(
                  color: AppColors.onSurfaceVariant,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        AppButton(
          label: 'Ya me siento más en calma',
          semanticsId: 'btn_sos_feel_calmer',
          leading: const Icon(
            Icons.favorite_outline_rounded,
            size: 19,
            color: AppColors.onPrimary,
          ),
          onPressed: _finishCalmly,
        ),
        const SizedBox(height: AppSpacing.md),
        AppButton(
          label: 'Escribir lo que siento aquí',
          variant: AppButtonVariant.secondary,
          semanticsId: 'btn_sos_open_letter',
          leading: const Icon(
            Icons.mail_outline_rounded,
            size: 19,
            color: AppColors.primary,
          ),
          onPressed: _openUnsentLetter,
        ),
      ],
    );
  }
}

class _EditReminderDialog extends StatefulWidget {
  const _EditReminderDialog({required this.initialText});

  final String initialText;

  @override
  State<_EditReminderDialog> createState() => _EditReminderDialogState();
}

class _EditReminderDialogState extends State<_EditReminderDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialText);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    Navigator.of(context).pop(_controller.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Personalizar recordatorio'),
      content: Semantics(
        identifier: 'input_sos_edit_reminder',
        label: 'Texto del recordatorio',
        textField: true,
        child: TextField(
          controller: _controller,
          maxLength: 120,
          maxLines: 2,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _submit(),
          decoration: const InputDecoration(
            hintText: 'Escribe una frase que te ayude a pausar...',
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () {
            FocusScope.of(context).unfocus();
            Navigator.of(context).pop();
          },
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: _submit,
          child: const Text('Guardar'),
        ),
      ],
    );
  }
}

class _StepPill extends StatelessWidget {
  const _StepPill({
    required this.label,
    required this.active,
    required this.done,
    required this.semanticsId,
    required this.onTap,
  });

  final String label;
  final bool active;
  final bool done;
  final String semanticsId;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bg = active
        ? AppColors.surfaceLowest
        : done
        ? AppColors.accentLime.withValues(alpha: 0.9)
        : Colors.white.withValues(alpha: 0.18);
    final fg = active
        ? AppColors.primary
        : done
        ? AppColors.onAccentLime
        : AppColors.onPrimary;

    return Expanded(
      child: Semantics(
        identifier: semanticsId,
        label: label,
        selected: active,
        button: true,
        child: Material(
          color: bg,
          borderRadius: BorderRadius.circular(AppRadii.pill),
          child: InkWell(
            borderRadius: BorderRadius.circular(AppRadii.pill),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
              child: Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: fg,
                  fontWeight: FontWeight.w700,
                  fontSize: 11,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
