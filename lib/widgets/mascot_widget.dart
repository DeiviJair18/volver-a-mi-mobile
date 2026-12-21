import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../core/theme.dart';

enum MascotVariant { welcome, transition, homeCorner, chatAvatar }

enum MascotMood {
  calm,
  happy,
  sad,
  anxious,
  tired,
  breathingIn,
  breathingOut,
  sleepy,
  empty,
}

MascotMood mascotMoodFromCheckin(String moodValue) {
  return switch (moodValue.trim().toLowerCase()) {
    'motivado' || 'agradecido' => MascotMood.happy,
    'triste' => MascotMood.sad,
    'ansioso' => MascotMood.anxious,
    'pensativo' => MascotMood.tired,
    _ => MascotMood.calm,
  };
}

class MascotWidget extends StatefulWidget {
  const MascotWidget({
    super.key,
    required this.variant,
    this.mood = MascotMood.calm,
    this.size,
    this.animate = true,
  });

  final MascotVariant variant;
  final MascotMood mood;
  final double? size;
  final bool animate;

  @override
  State<MascotWidget> createState() => _MascotWidgetState();
}

class _MascotWidgetState extends State<MascotWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3600),
    );
    if (widget.animate && _shouldFloatByDefault) {
      _controller.repeat(reverse: true);
    }
  }

  bool get _shouldFloatByDefault =>
      widget.variant == MascotVariant.transition ||
      widget.variant == MascotVariant.welcome;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final defaultWidth = switch (widget.variant) {
      MascotVariant.welcome => 98.0,
      MascotVariant.transition => 148.0,
      MascotVariant.homeCorner => 72.0,
      MascotVariant.chatAvatar => 42.0,
    };
    final width = widget.size ?? defaultWidth;
    final height = switch (widget.variant) {
      MascotVariant.welcome => width * (92 / 96),
      MascotVariant.transition => width * (112 / 120),
      MascotVariant.homeCorner => width * (76 / 80),
      MascotVariant.chatAvatar => width,
    };

    final painter = CustomPaint(
      size: Size(width, height),
      painter: _MascotPainter(variant: widget.variant, mood: widget.mood),
    );

    if (!widget.animate || reduceMotion || !_shouldFloatByDefault) {
      return ExcludeSemantics(child: painter);
    }

    final amplitude = widget.variant == MascotVariant.transition ? 8.0 : 3.5;

    return ExcludeSemantics(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          final wave = math.sin(_controller.value * math.pi);
          final scale = 1.0 + (wave * 0.02);
          return Transform.translate(
            offset: Offset(0, -amplitude * wave),
            child: Transform.scale(scale: scale, child: child),
          );
        },
        child: painter,
      ),
    );
  }
}

class _MascotPainter extends CustomPainter {
  const _MascotPainter({required this.variant, required this.mood});

  final MascotVariant variant;
  final MascotMood mood;

  @override
  void paint(Canvas canvas, Size size) {
    switch (variant) {
      case MascotVariant.welcome:
        _paintFullMascot(
          canvas,
          size,
          strokeColor: AppColors.tertiary,
          showShadow: true,
          showHalo: false,
          showPaws: true,
        );
      case MascotVariant.transition:
        _paintFullMascot(
          canvas,
          size,
          strokeColor: AppColors.tertiary,
          showShadow: false,
          showHalo: true,
          showPaws: true,
        );
      case MascotVariant.homeCorner:
        _paintFullMascot(
          canvas,
          size,
          strokeColor: AppColors.primaryContainer,
          showShadow: false,
          showHalo: false,
          showPaws: false,
        );
      case MascotVariant.chatAvatar:
        _paintChatAvatar(canvas, size);
    }
  }

  void _paintFullMascot(
    Canvas canvas,
    Size size, {
    required Color strokeColor,
    required bool showShadow,
    required bool showHalo,
    required bool showPaws,
  }) {
    final sx = size.width / 120;
    final sy = size.height / 112;
    canvas.save();
    canvas.scale(sx, sy);

    if (showHalo) {
      canvas.drawCircle(
        const Offset(60, 58),
        46,
        Paint()..color = Colors.white.withValues(alpha: 0.45),
      );
    }

    if (showShadow) {
      canvas.drawOval(
        Rect.fromCenter(center: const Offset(60, 102), width: 66, height: 12),
        Paint()..color = AppColors.tertiary.withValues(alpha: 0.28),
      );
    }

    _paintSparkles(canvas);

    final fillCream = Paint()..color = AppColors.surface;
    final fillLilac = Paint()..color = AppColors.primaryContainer;
    final strokePaint = Paint()
      ..color = strokeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // Ears
    for (final cx in [38.0, 82.0]) {
      canvas.drawCircle(Offset(cx, 30), 12, fillCream);
      canvas.drawCircle(Offset(cx, 30), 12, strokePaint);
      canvas.drawCircle(Offset(cx, 30), 6, fillLilac);
    }

    // Chubby rounded body
    final bodyPath = Path()
      ..moveTo(28, 66)
      ..cubicTo(28, 45, 41, 26, 60, 26)
      ..cubicTo(79, 26, 92, 45, 92, 66)
      ..cubicTo(92, 84, 80, 95, 60, 95)
      ..cubicTo(40, 95, 28, 84, 28, 66)
      ..close();
    canvas.drawPath(bodyPath, fillCream);
    canvas.drawPath(bodyPath, strokePaint);

    // Lavender belly patch
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(60, 74), width: 36, height: 28),
      fillLilac,
    );

    // Resting paws
    if (showPaws) {
      _drawRotatedPaw(
        canvas,
        center: const Offset(42, 71),
        angleRad: -0.31,
        fill: fillCream,
        stroke: strokePaint,
      );
      _drawRotatedPaw(
        canvas,
        center: const Offset(78, 71),
        angleRad: 0.31,
        fill: fillCream,
        stroke: strokePaint,
      );
    }

    _paintExpression(canvas);

    canvas.restore();
  }

  void _paintSparkles(Canvas canvas) {
    final sparkleCenter = switch (mood) {
      MascotMood.happy => const Offset(102, 21),
      MascotMood.breathingIn => const Offset(101, 18),
      MascotMood.breathingOut => const Offset(100, 31),
      MascotMood.sad || MascotMood.tired => const Offset(99, 32),
      MascotMood.sleepy || MascotMood.empty => const Offset(98, 29),
      _ => const Offset(100, 25),
    };
    final sparkleRadius = switch (mood) {
      MascotMood.happy || MascotMood.breathingIn => 10.5,
      MascotMood.empty || MascotMood.sleepy => 7.2,
      _ => 9.0,
    };
    final sparkleAlpha = (mood == MascotMood.empty || mood == MascotMood.sleepy)
        ? 0.82
        : 1.0;

    _drawFourPointStar(
      canvas,
      center: sparkleCenter,
      outerRadius: sparkleRadius,
      innerRadius: sparkleRadius * 0.26,
      color: AppColors.accentLime.withValues(alpha: sparkleAlpha),
    );

    if (mood == MascotMood.happy || mood == MascotMood.breathingIn) {
      canvas.drawCircle(
        const Offset(109, 35),
        2.6,
        Paint()..color = AppColors.accentLime.withValues(alpha: 0.85),
      );
    }

    if (mood == MascotMood.sleepy) {
      _drawSleepyZ(canvas, const Offset(92, 16), scale: 0.85);
      _drawSleepyZ(canvas, const Offset(101, 10), scale: 0.6);
    }

    // Subtle white sparkle near left ear
    _drawFourPointStar(
      canvas,
      center: const Offset(20, 33),
      outerRadius: mood == MascotMood.happy ? 6.0 : 5.0,
      innerRadius: 1.4,
      color: Colors.white.withValues(alpha: 0.92),
    );
  }

  void _drawSleepyZ(Canvas canvas, Offset origin, {required double scale}) {
    final zPaint = Paint()
      ..color = AppColors.tertiary.withValues(alpha: 0.72)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final w = 7.0 * scale;
    final h = 8.0 * scale;
    final path = Path()
      ..moveTo(origin.dx, origin.dy)
      ..lineTo(origin.dx + w, origin.dy)
      ..lineTo(origin.dx, origin.dy + h)
      ..lineTo(origin.dx + w, origin.dy + h);
    canvas.drawPath(path, zPaint);
  }

  void _paintExpression(Canvas canvas) {
    final facePaint = Paint()
      ..color = AppColors.onSurfaceVariant
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;

    final browPaint = Paint()
      ..color = AppColors.onSurfaceVariant.withValues(alpha: 0.72)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round;

    final dotPaint = Paint()..color = AppColors.onSurfaceVariant;

    // Rosy peach cheeks (intensity adapts gently by mood)
    final cheekAlpha = switch (mood) {
      MascotMood.happy || MascotMood.breathingIn => 0.68,
      MascotMood.sad || MascotMood.empty => 0.34,
      _ => 0.52,
    };
    final cheekPaint = Paint()
      ..color = AppColors.secondary.withValues(alpha: cheekAlpha);
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(41, 56), width: 10, height: 6),
      cheekPaint,
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(79, 56), width: 10, height: 6),
      cheekPaint,
    );

    switch (mood) {
      case MascotMood.happy:
        // Cheerful upward curved eyes
        final leftEye = Path()
          ..moveTo(44, 51)
          ..cubicTo(46, 46.5, 50, 46.5, 52, 51);
        final rightEye = Path()
          ..moveTo(68, 51)
          ..cubicTo(70, 46.5, 74, 46.5, 76, 51);
        canvas.drawPath(leftEye, facePaint);
        canvas.drawPath(rightEye, facePaint);

        final smile = Path()
          ..moveTo(54.5, 55.5)
          ..cubicTo(57.2, 59.8, 62.8, 59.8, 65.5, 55.5);
        canvas.drawPath(smile, facePaint);

      case MascotMood.sad:
        // Gentle empathetic tilted brows + softened eyes + tender small mouth
        canvas.drawLine(const Offset(43, 45.5), const Offset(51, 43.2), browPaint);
        canvas.drawLine(const Offset(77, 45.5), const Offset(69, 43.2), browPaint);

        final leftEye = Path()
          ..moveTo(44, 51)
          ..cubicTo(46.5, 53.2, 50, 53.2, 52, 51);
        final rightEye = Path()
          ..moveTo(68, 51)
          ..cubicTo(70, 53.2, 73.5, 53.2, 76, 51);
        canvas.drawPath(leftEye, facePaint);
        canvas.drawPath(rightEye, facePaint);

        final mouth = Path()
          ..moveTo(57, 58)
          ..cubicTo(58.5, 56.6, 61.5, 56.6, 63, 58);
        canvas.drawPath(mouth, facePaint);

      case MascotMood.anxious:
        // Concerned soft brows + attentive soft dot eyes + calm small 'o'
        canvas.drawLine(const Offset(43, 44.5), const Offset(51, 42.5), browPaint);
        canvas.drawLine(const Offset(77, 44.5), const Offset(69, 42.5), browPaint);

        canvas.drawCircle(const Offset(48, 50), 2.8, dotPaint);
        canvas.drawCircle(const Offset(72, 50), 2.8, dotPaint);
        canvas.drawCircle(
          const Offset(47.2, 49.1),
          0.9,
          Paint()..color = Colors.white,
        );
        canvas.drawCircle(
          const Offset(71.2, 49.1),
          0.9,
          Paint()..color = Colors.white,
        );

        canvas.drawOval(
          Rect.fromCenter(center: const Offset(60, 57.5), width: 4.8, height: 3.6),
          facePaint..strokeWidth = 2.0,
        );

      case MascotMood.tired:
        // Soft relaxed flat-lidded eyes + gentle tiny mouth
        canvas.drawLine(const Offset(44, 50.5), const Offset(52, 50.5), facePaint);
        canvas.drawLine(const Offset(68, 50.5), const Offset(76, 50.5), facePaint);
        canvas.drawLine(const Offset(45, 45.2), const Offset(51, 46.2), browPaint);
        canvas.drawLine(const Offset(75, 45.2), const Offset(69, 46.2), browPaint);

        final mouth = Path()
          ..moveTo(57.2, 57)
          ..cubicTo(58.8, 58.1, 61.2, 58.1, 62.8, 57);
        canvas.drawPath(mouth, facePaint);

      case MascotMood.breathingIn:
        // Soft lifted closed eyes + serene small inhale 'o'
        final leftEye = Path()
          ..moveTo(44, 49.5)
          ..cubicTo(46, 47.0, 50, 47.0, 52, 49.5);
        final rightEye = Path()
          ..moveTo(68, 49.5)
          ..cubicTo(70, 47.0, 74, 47.0, 76, 49.5);
        canvas.drawPath(leftEye, facePaint);
        canvas.drawPath(rightEye, facePaint);

        canvas.drawCircle(
          const Offset(60, 57),
          2.6,
          facePaint..strokeWidth = 2.1,
        );

      case MascotMood.breathingOut:
        // Deeply relaxed closed downward curves + soft release smile
        final leftEye = Path()
          ..moveTo(44, 50.5)
          ..cubicTo(46, 54.0, 50, 54.0, 52, 50.5);
        final rightEye = Path()
          ..moveTo(68, 50.5)
          ..cubicTo(70, 54.0, 74, 54.0, 76, 50.5);
        canvas.drawPath(leftEye, facePaint);
        canvas.drawPath(rightEye, facePaint);

        final smile = Path()
          ..moveTo(56.5, 56.8)
          ..cubicTo(58.2, 58.8, 61.8, 58.8, 63.5, 56.8);
        canvas.drawPath(smile, facePaint);

      case MascotMood.sleepy:
      case MascotMood.empty:
        // Peaceful resting closed eyes + tiny soft mouth
        final leftEye = Path()
          ..moveTo(44, 51)
          ..cubicTo(46.2, 53.6, 49.8, 53.6, 52, 51);
        final rightEye = Path()
          ..moveTo(68, 51)
          ..cubicTo(70.2, 53.6, 73.8, 53.6, 76, 51);
        canvas.drawPath(leftEye, facePaint);
        canvas.drawPath(rightEye, facePaint);

        final mouth = Path()
          ..moveTo(57.5, 57.2)
          ..cubicTo(59, 58.2, 61, 58.2, 62.5, 57.2);
        canvas.drawPath(mouth, facePaint);

      case MascotMood.calm:
        // Classic peaceful closed eyes + serene smile
        final leftEye = Path()
          ..moveTo(44, 50)
          ..cubicTo(46, 53, 50, 53, 52, 50);
        final rightEye = Path()
          ..moveTo(68, 50)
          ..cubicTo(70, 53, 74, 53, 76, 50);
        canvas.drawPath(leftEye, facePaint);
        canvas.drawPath(rightEye, facePaint);

        final smile = Path()
          ..moveTo(56, 56.5)
          ..cubicTo(57.6, 58.6, 62.4, 58.6, 64, 56.5);
        canvas.drawPath(smile, facePaint);
    }
  }

  void _paintChatAvatar(Canvas canvas, Size size) {
    final sx = size.width / 48;
    final sy = size.height / 48;
    canvas.save();
    canvas.scale(sx, sy);

    _drawFourPointStar(
      canvas,
      center: const Offset(39, 11),
      outerRadius: 4,
      innerRadius: 1.1,
      color: AppColors.accentLime,
    );

    final fillCream = Paint()..color = AppColors.surface;
    final fillLilac = Paint()..color = AppColors.primaryContainer;
    final strokePaint = Paint()
      ..color = AppColors.tertiary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;

    for (final cx in [15.0, 33.0]) {
      canvas.drawCircle(Offset(cx, 17), 6, fillCream);
      canvas.drawCircle(Offset(cx, 17), 6, strokePaint);
      canvas.drawCircle(Offset(cx, 17), 3, fillLilac);
    }

    final headRect = Rect.fromCenter(
      center: const Offset(24, 27),
      width: 28,
      height: 25,
    );
    canvas.drawOval(headRect, fillCream);
    canvas.drawOval(headRect, strokePaint);

    final facePaint = Paint()
      ..color = AppColors.onSurfaceVariant
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;

    final leftEye = Path()
      ..moveTo(17.5, 25)
      ..cubicTo(18.5, 26.6, 20.5, 26.6, 21.5, 25);
    final rightEye = Path()
      ..moveTo(26.5, 25)
      ..cubicTo(27.5, 26.6, 29.5, 26.6, 30.5, 25);
    canvas.drawPath(leftEye, facePaint);
    canvas.drawPath(rightEye, facePaint);

    final cheekPaint = Paint()
      ..color = AppColors.secondary.withValues(alpha: 0.55);
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(16, 28.5), width: 5.2, height: 3.2),
      cheekPaint,
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(32, 28.5), width: 5.2, height: 3.2),
      cheekPaint,
    );

    final smile = Path()
      ..moveTo(22, 29)
      ..cubicTo(23, 30.2, 25, 30.2, 26, 29);
    canvas.drawPath(smile, facePaint);

    canvas.restore();
  }

  void _drawRotatedPaw(
    Canvas canvas, {
    required Offset center,
    required double angleRad,
    required Paint fill,
    required Paint stroke,
  }) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angleRad);
    final rect = Rect.fromCenter(center: Offset.zero, width: 16, height: 12);
    canvas.drawOval(rect, fill);
    canvas.drawOval(rect, stroke);
    canvas.restore();
  }

  void _drawFourPointStar(
    Canvas canvas, {
    required Offset center,
    required double outerRadius,
    required double innerRadius,
    required Color color,
  }) {
    final path = Path()
      ..moveTo(center.dx, center.dy - outerRadius)
      ..lineTo(center.dx + innerRadius, center.dy - innerRadius)
      ..lineTo(center.dx + outerRadius, center.dy)
      ..lineTo(center.dx + innerRadius, center.dy + innerRadius)
      ..lineTo(center.dx, center.dy + outerRadius)
      ..lineTo(center.dx - innerRadius, center.dy + innerRadius)
      ..lineTo(center.dx - outerRadius, center.dy)
      ..lineTo(center.dx - innerRadius, center.dy - innerRadius)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _MascotPainter oldDelegate) =>
      oldDelegate.variant != variant || oldDelegate.mood != mood;
}
