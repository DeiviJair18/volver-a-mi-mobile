import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../core/theme.dart';

enum MascotVariant { welcome, transition, homeCorner, chatAvatar }

class MascotWidget extends StatefulWidget {
  const MascotWidget({
    super.key,
    required this.variant,
    this.size,
    this.animate = true,
  });

  final MascotVariant variant;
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
      painter: _MascotPainter(variant: widget.variant),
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
  const _MascotPainter({required this.variant});

  final MascotVariant variant;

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

    // Lime sparkle floating near right ear
    _drawFourPointStar(
      canvas,
      center: const Offset(100, 25),
      outerRadius: 9,
      innerRadius: 2.3,
      color: AppColors.accentLime,
    );

    // Subtle white sparkle/dot near left ear
    _drawFourPointStar(
      canvas,
      center: const Offset(20, 33),
      outerRadius: 5,
      innerRadius: 1.4,
      color: Colors.white.withValues(alpha: 0.92),
    );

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

    final facePaint = Paint()
      ..color = AppColors.onSurfaceVariant
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;

    // Peaceful closed eyes
    final leftEye = Path()
      ..moveTo(44, 50)
      ..cubicTo(46, 53, 50, 53, 52, 50);
    final rightEye = Path()
      ..moveTo(68, 50)
      ..cubicTo(70, 53, 74, 53, 76, 50);
    canvas.drawPath(leftEye, facePaint);
    canvas.drawPath(rightEye, facePaint);

    // Rosy peach cheeks
    final cheekPaint = Paint()
      ..color = AppColors.secondary.withValues(alpha: 0.52);
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(41, 56), width: 10, height: 6),
      cheekPaint,
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(79, 56), width: 10, height: 6),
      cheekPaint,
    );

    // Serene smile
    final smile = Path()
      ..moveTo(56, 56.5)
      ..cubicTo(57.6, 58.6, 62.4, 58.6, 64, 56.5);
    canvas.drawPath(smile, facePaint);

    canvas.restore();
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
      oldDelegate.variant != variant;
}
