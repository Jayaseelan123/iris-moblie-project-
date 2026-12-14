import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import 'civil_calculator_engine.dart';

class ShapeDiagramBox extends StatelessWidget {
  const ShapeDiagramBox({
    super.key,
    required this.painter,
    required this.title,
    this.subtitle,
  });

  final CustomPainter painter;
  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Text(
                  'Illustrative · Not to scale',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ],
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 2),
            Text(
              subtitle!,
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.textSecondary,
              ),
            ),
          ],
          const SizedBox(height: 10),
          SizedBox(
            height: 150,
            width: double.infinity,
            child: CustomPaint(painter: painter),
          ),
        ],
      ),
    );
  }
}

class AreaShapePainter extends CustomPainter {
  AreaShapePainter({required this.shape, required this.unit});

  final AreaShape shape;
  final String unit;

  @override
  void paint(Canvas canvas, Size size) {
    final fill = Paint()
      ..color = AppColors.primary.withValues(alpha: 0.10)
      ..style = PaintingStyle.fill;
    final stroke = Paint()
      ..color = AppColors.primary
      ..strokeWidth = 2.2
      ..style = PaintingStyle.stroke;
    final diagPaint = Paint()
      ..color = AppColors.warning
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;

    final cx = size.width / 2;
    final cy = size.height / 2;
    final w = math.min(size.width * 0.56, 170.0);
    final h = math.min(size.height * 0.66, 98.0);

    switch (shape) {
      case AreaShape.square:
      case AreaShape.squareLand:
        final s = math.min(w, h);
        final r = Rect.fromCenter(center: Offset(cx, cy), width: s, height: s);
        canvas.drawRect(r, fill);
        canvas.drawRect(r, stroke);
        _drawDashed(canvas, r.bottomLeft, r.topRight, diagPaint);
        _label(canvas, 's ($unit)', Offset(cx, r.bottom + 12));
        _label(
          canvas,
          'd = s√2',
          Offset(cx + 12, cy - 8),
          color: AppColors.warning,
        );
        break;

      case AreaShape.rectangle:
      case AreaShape.rectangularLand:
        final r = Rect.fromCenter(center: Offset(cx, cy), width: w, height: h);
        canvas.drawRect(r, fill);
        canvas.drawRect(r, stroke);
        _drawDashed(canvas, r.bottomLeft, r.topRight, diagPaint);
        _label(canvas, 'L ($unit)', Offset(cx, r.bottom + 12));
        _label(canvas, 'W ($unit)', Offset(r.right + 22, cy));
        _label(canvas, 'd', Offset(cx - 10, cy - 8), color: AppColors.warning);
        break;

      case AreaShape.triangle:
      case AreaShape.triangularLandPlot:
        final p = Path()
          ..moveTo(cx - w * 0.48, cy + h * 0.48)
          ..lineTo(cx + w * 0.48, cy + h * 0.48)
          ..lineTo(cx - w * 0.10, cy - h * 0.48)
          ..close();
        canvas.drawPath(p, fill);
        canvas.drawPath(p, stroke);
        if (shape == AreaShape.triangle) {
          _drawDashed(
            canvas,
            Offset(cx - w * 0.10, cy - h * 0.48),
            Offset(cx - w * 0.10, cy + h * 0.48),
            diagPaint,
          );
          _label(canvas, 'b ($unit)', Offset(cx, cy + h * 0.48 + 12));
          _label(
            canvas,
            'h ($unit)',
            Offset(cx - w * 0.10 + 22, cy),
            color: AppColors.warning,
          );
        } else {
          _label(canvas, 'a', Offset(cx, cy + h * 0.48 + 12));
          _label(canvas, 'b', Offset(cx - w * 0.34, cy));
          _label(canvas, 'c', Offset(cx + w * 0.25, cy));
        }
        break;

      case AreaShape.rightTriangle:
        final p = Path()
          ..moveTo(cx - w * 0.45, cy + h * 0.45)
          ..lineTo(cx + w * 0.45, cy + h * 0.45)
          ..lineTo(cx - w * 0.45, cy - h * 0.45)
          ..close();
        canvas.drawPath(p, fill);
        canvas.drawPath(p, stroke);
        _drawDashed(
          canvas,
          Offset(cx - w * 0.45, cy - h * 0.45),
          Offset(cx + w * 0.45, cy + h * 0.45),
          diagPaint,
        );
        _label(canvas, 'b ($unit)', Offset(cx, cy + h * 0.45 + 12));
        _label(canvas, 'h ($unit)', Offset(cx - w * 0.45 - 24, cy));
        _label(
          canvas,
          'hyp',
          Offset(cx + 12, cy - 8),
          color: AppColors.warning,
        );
        break;

      case AreaShape.equilateralTriangle:
        final s = h * 1.05;
        final p = Path()
          ..moveTo(cx - s / 2, cy + h * 0.45)
          ..lineTo(cx + s / 2, cy + h * 0.45)
          ..lineTo(cx, cy - h * 0.45)
          ..close();
        canvas.drawPath(p, fill);
        canvas.drawPath(p, stroke);
        _label(canvas, 's ($unit)', Offset(cx, cy + h * 0.45 + 12));
        break;

      case AreaShape.parallelogram:
        final shift = w * 0.18;
        final p = Path()
          ..moveTo(cx - w * 0.45 + shift, cy - h * 0.42)
          ..lineTo(cx + w * 0.45, cy - h * 0.42)
          ..lineTo(cx + w * 0.45 - shift, cy + h * 0.42)
          ..lineTo(cx - w * 0.45, cy + h * 0.42)
          ..close();
        canvas.drawPath(p, fill);
        canvas.drawPath(p, stroke);
        _drawDashed(
          canvas,
          Offset(cx - w * 0.45 + shift, cy - h * 0.42),
          Offset(cx - w * 0.45 + shift, cy + h * 0.42),
          diagPaint,
        );
        _label(canvas, 'b ($unit)', Offset(cx, cy + h * 0.42 + 12));
        _label(
          canvas,
          'h',
          Offset(cx - w * 0.45 + shift + 10, cy),
          color: AppColors.warning,
        );
        break;

      case AreaShape.trapezoid:
      case AreaShape.trapezoidalLandPlot:
        final p = Path()
          ..moveTo(cx - w * 0.30, cy - h * 0.42)
          ..lineTo(cx + w * 0.30, cy - h * 0.42)
          ..lineTo(cx + w * 0.48, cy + h * 0.42)
          ..lineTo(cx - w * 0.48, cy + h * 0.42)
          ..close();
        canvas.drawPath(p, fill);
        canvas.drawPath(p, stroke);
        _drawDashed(
          canvas,
          Offset(cx - w * 0.30, cy - h * 0.42),
          Offset(cx - w * 0.30, cy + h * 0.42),
          diagPaint,
        );
        _label(canvas, 'a ($unit)', Offset(cx, cy - h * 0.42 - 11));
        _label(canvas, 'b ($unit)', Offset(cx, cy + h * 0.42 + 12));
        _label(
          canvas,
          'h',
          Offset(cx - w * 0.30 + 10, cy),
          color: AppColors.warning,
        );
        break;

      case AreaShape.rhombus:
      case AreaShape.kite:
        final top = shape == AreaShape.kite ? cy - h * 0.36 : cy - h * 0.48;
        final bot = shape == AreaShape.kite ? cy + h * 0.56 : cy + h * 0.48;
        final midY = shape == AreaShape.kite ? cy - h * 0.08 : cy;
        final p = Path()
          ..moveTo(cx, top)
          ..lineTo(cx + w * 0.38, midY)
          ..lineTo(cx, bot)
          ..lineTo(cx - w * 0.38, midY)
          ..close();
        canvas.drawPath(p, fill);
        canvas.drawPath(p, stroke);
        _drawDashed(canvas, Offset(cx, top), Offset(cx, bot), diagPaint);
        _drawDashed(
          canvas,
          Offset(cx - w * 0.38, midY),
          Offset(cx + w * 0.38, midY),
          diagPaint,
        );
        _label(
          canvas,
          'd₁',
          Offset(cx + 12, cy + 12),
          color: AppColors.warning,
        );
        _label(
          canvas,
          'd₂',
          Offset(cx + w * 0.20, midY - 10),
          color: AppColors.warning,
        );
        break;

      case AreaShape.circle:
        final r = h * 0.48;
        canvas.drawCircle(Offset(cx, cy), r, fill);
        canvas.drawCircle(Offset(cx, cy), r, stroke);
        _drawDashed(canvas, Offset(cx, cy), Offset(cx + r, cy), diagPaint);
        _label(
          canvas,
          'r ($unit)',
          Offset(cx + r * 0.5, cy - 10),
          color: AppColors.warning,
        );
        break;

      case AreaShape.semicircle:
        final r = h * 0.62;
        final rect = Rect.fromCircle(
          center: Offset(cx, cy + r * 0.35),
          radius: r,
        );
        final p = Path()
          ..arcTo(rect, math.pi, math.pi, false)
          ..close();
        canvas.drawPath(p, fill);
        canvas.drawPath(p, stroke);
        _drawDashed(
          canvas,
          Offset(cx, cy + r * 0.35),
          Offset(cx + r, cy + r * 0.35),
          diagPaint,
        );
        _label(
          canvas,
          'r ($unit)',
          Offset(cx + r * 0.5, cy + r * 0.35 + 12),
          color: AppColors.warning,
        );
        break;

      case AreaShape.quarterCircle:
        final r = h * 0.85;
        final origin = Offset(cx - r * 0.45, cy + r * 0.42);
        final rect = Rect.fromCircle(center: origin, radius: r);
        final p = Path()
          ..moveTo(origin.dx, origin.dy)
          ..lineTo(origin.dx + r, origin.dy)
          ..arcTo(rect, 0, -math.pi / 2, false)
          ..close();
        canvas.drawPath(p, fill);
        canvas.drawPath(p, stroke);
        _label(
          canvas,
          'r ($unit)',
          Offset(origin.dx + r * 0.5, origin.dy + 12),
        );
        break;

      case AreaShape.ellipse:
        final rect = Rect.fromCenter(
          center: Offset(cx, cy),
          width: w,
          height: h * 0.72,
        );
        canvas.drawOval(rect, fill);
        canvas.drawOval(rect, stroke);
        _drawDashed(
          canvas,
          Offset(cx, cy),
          Offset(cx + w * 0.5, cy),
          diagPaint,
        );
        _drawDashed(
          canvas,
          Offset(cx, cy),
          Offset(cx, cy - h * 0.36),
          diagPaint,
        );
        _label(
          canvas,
          'a',
          Offset(cx + w * 0.25, cy + 10),
          color: AppColors.warning,
        );
        _label(
          canvas,
          'b',
          Offset(cx - 10, cy - h * 0.18),
          color: AppColors.warning,
        );
        break;

      case AreaShape.lShape:
        final p = Path()
          ..moveTo(cx - w * 0.42, cy - h * 0.46)
          ..lineTo(cx - w * 0.04, cy - h * 0.46)
          ..lineTo(cx - w * 0.04, cy + h * 0.05)
          ..lineTo(cx + w * 0.42, cy + h * 0.05)
          ..lineTo(cx + w * 0.42, cy + h * 0.46)
          ..lineTo(cx - w * 0.42, cy + h * 0.46)
          ..close();
        canvas.drawPath(p, fill);
        canvas.drawPath(p, stroke);
        _label(canvas, 'Outer L × W − Cutout', Offset(cx, cy + h * 0.46 + 12));
        break;

      case AreaShape.tShape:
        final p = Path()
          ..moveTo(cx - w * 0.44, cy - h * 0.46)
          ..lineTo(cx + w * 0.44, cy - h * 0.46)
          ..lineTo(cx + w * 0.44, cy - h * 0.15)
          ..lineTo(cx + w * 0.14, cy - h * 0.15)
          ..lineTo(cx + w * 0.14, cy + h * 0.46)
          ..lineTo(cx - w * 0.14, cy + h * 0.46)
          ..lineTo(cx - w * 0.14, cy - h * 0.15)
          ..lineTo(cx - w * 0.44, cy - h * 0.15)
          ..close();
        canvas.drawPath(p, fill);
        canvas.drawPath(p, stroke);
        _label(canvas, 'Flange + Web', Offset(cx, cy + h * 0.46 + 12));
        break;

      case AreaShape.uShape:
        final p = Path()
          ..moveTo(cx - w * 0.44, cy - h * 0.46)
          ..lineTo(cx - w * 0.18, cy - h * 0.46)
          ..lineTo(cx - w * 0.18, cy + h * 0.12)
          ..lineTo(cx + w * 0.18, cy + h * 0.12)
          ..lineTo(cx + w * 0.18, cy - h * 0.46)
          ..lineTo(cx + w * 0.44, cy - h * 0.46)
          ..lineTo(cx + w * 0.44, cy + h * 0.46)
          ..lineTo(cx - w * 0.44, cy + h * 0.46)
          ..close();
        canvas.drawPath(p, fill);
        canvas.drawPath(p, stroke);
        _label(canvas, 'Outer − Inner Opening', Offset(cx, cy + h * 0.46 + 12));
        break;

      case AreaShape.fourSidedPlot:
        final p = Path()
          ..moveTo(cx - w * 0.42, cy + h * 0.40)
          ..lineTo(cx + w * 0.46, cy + h * 0.34)
          ..lineTo(cx + w * 0.32, cy - h * 0.44)
          ..lineTo(cx - w * 0.34, cy - h * 0.28)
          ..close();
        canvas.drawPath(p, fill);
        canvas.drawPath(p, stroke);
        _drawDashed(
          canvas,
          Offset(cx - w * 0.42, cy + h * 0.40),
          Offset(cx + w * 0.32, cy - h * 0.44),
          diagPaint,
        );
        _label(canvas, 'A', Offset(cx, cy + h * 0.42 + 10));
        _label(canvas, 'B', Offset(cx + w * 0.46, cy));
        _label(canvas, 'C', Offset(cx, cy - h * 0.44));
        _label(canvas, 'D', Offset(cx - w * 0.45, cy));
        _label(canvas, 'Diag', Offset(cx, cy - 6), color: AppColors.warning);
        break;

      case AreaShape.irregularPolygon:
        final p = Path()
          ..moveTo(cx - w * 0.42, cy + h * 0.34)
          ..lineTo(cx + w * 0.12, cy + h * 0.46)
          ..lineTo(cx + w * 0.46, cy + h * 0.05)
          ..lineTo(cx + w * 0.24, cy - h * 0.44)
          ..lineTo(cx - w * 0.30, cy - h * 0.30)
          ..close();
        canvas.drawPath(p, fill);
        canvas.drawPath(p, stroke);
        _label(canvas, 'Polygon (xᵢ, yᵢ)', Offset(cx, cy + h * 0.46 + 12));
        break;
    }
  }

  @override
  bool shouldRepaint(covariant AreaShapePainter oldDelegate) =>
      oldDelegate.shape != shape || oldDelegate.unit != unit;
}

class VolumeShapePainter extends CustomPainter {
  VolumeShapePainter({required this.shape, required this.unit});

  final VolumeShape shape;
  final String unit;

  @override
  void paint(Canvas canvas, Size size) {
    final fill = Paint()
      ..color = AppColors.primary.withValues(alpha: 0.10)
      ..style = PaintingStyle.fill;
    final stroke = Paint()
      ..color = AppColors.primary
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;
    final diagPaint = Paint()
      ..color = AppColors.warning
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;

    final cx = size.width / 2;
    final cy = size.height / 2;
    final w = 110.0;
    final h = 68.0;
    final dx = 28.0;
    final dy = -20.0;

    switch (shape) {
      case VolumeShape.cube:
      case VolumeShape.cuboid:
      case VolumeShape.rectangularPrism:
      case VolumeShape.squarePrism:
      case VolumeShape.combinedConcreteVolume:
      case VolumeShape.irregularExcavation:
        final front = Rect.fromCenter(
          center: Offset(cx - 10, cy + 10),
          width: w,
          height: h,
        );
        final back = front.shift(Offset(dx, dy));
        canvas.drawRect(back, fill);
        canvas.drawRect(front, fill);
        canvas.drawRect(back, stroke);
        canvas.drawRect(front, stroke);
        canvas.drawLine(front.topLeft, back.topLeft, stroke);
        canvas.drawLine(front.topRight, back.topRight, stroke);
        canvas.drawLine(front.bottomLeft, back.bottomLeft, stroke);
        canvas.drawLine(front.bottomRight, back.bottomRight, stroke);
        if (shape == VolumeShape.cuboid || shape == VolumeShape.cube) {
          _drawDashed(canvas, front.bottomLeft, back.topRight, diagPaint);
          _label(canvas, 'D', Offset(cx + 4, cy - 2), color: AppColors.warning);
        }
        _label(canvas, 'L ($unit)', Offset(front.center.dx, front.bottom + 12));
        _label(canvas, 'H ($unit)', Offset(front.left - 22, front.center.dy));
        break;

      case VolumeShape.cylinder:
      case VolumeShape.hollowCylinder:
        final top = Rect.fromCenter(
          center: Offset(cx, cy - 32),
          width: 92,
          height: 26,
        );
        final bot = Rect.fromCenter(
          center: Offset(cx, cy + 32),
          width: 92,
          height: 26,
        );
        canvas.drawOval(top, fill);
        canvas.drawOval(bot, fill);
        canvas.drawOval(top, stroke);
        canvas.drawOval(bot, stroke);
        canvas.drawLine(
          Offset(top.left, top.center.dy),
          Offset(bot.left, bot.center.dy),
          stroke,
        );
        canvas.drawLine(
          Offset(top.right, top.center.dy),
          Offset(bot.right, bot.center.dy),
          stroke,
        );
        if (shape == VolumeShape.hollowCylinder) {
          final innerTop = Rect.fromCenter(
            center: top.center,
            width: 46,
            height: 13,
          );
          canvas.drawOval(innerTop, diagPaint);
          _label(canvas, 'R / r ($unit)', Offset(cx, top.top - 10));
        } else {
          _label(canvas, 'r ($unit)', Offset(cx + 22, top.center.dy - 14));
        }
        _label(canvas, 'H ($unit)', Offset(top.right + 22, cy));
        break;

      case VolumeShape.cone:
      case VolumeShape.frustumCone:
        final bot = Rect.fromCenter(
          center: Offset(cx, cy + 34),
          width: 100,
          height: 24,
        );
        canvas.drawOval(bot, fill);
        canvas.drawOval(bot, stroke);
        if (shape == VolumeShape.cone) {
          final apex = Offset(cx, cy - 42);
          canvas.drawLine(apex, Offset(bot.left, bot.center.dy), stroke);
          canvas.drawLine(apex, Offset(bot.right, bot.center.dy), stroke);
          _drawDashed(canvas, apex, bot.center, diagPaint);
        } else {
          final top = Rect.fromCenter(
            center: Offset(cx, cy - 30),
            width: 52,
            height: 14,
          );
          canvas.drawOval(top, fill);
          canvas.drawOval(top, stroke);
          canvas.drawLine(
            Offset(top.left, top.center.dy),
            Offset(bot.left, bot.center.dy),
            stroke,
          );
          canvas.drawLine(
            Offset(top.right, top.center.dy),
            Offset(bot.right, bot.center.dy),
            stroke,
          );
        }
        _label(
          canvas,
          'H ($unit)',
          Offset(cx + 18, cy),
          color: AppColors.warning,
        );
        break;

      case VolumeShape.sphere:
      case VolumeShape.hemisphere:
        const r = 46.0;
        if (shape == VolumeShape.sphere) {
          canvas.drawCircle(Offset(cx, cy), r, fill);
          canvas.drawCircle(Offset(cx, cy), r, stroke);
          canvas.drawOval(
            Rect.fromCenter(center: Offset(cx, cy), width: r * 2, height: 24),
            diagPaint,
          );
          _label(
            canvas,
            'r ($unit)',
            Offset(cx + r * 0.5, cy - 12),
            color: AppColors.warning,
          );
        } else {
          final rect = Rect.fromCircle(center: Offset(cx, cy + 16), radius: r);
          final p = Path()
            ..arcTo(rect, math.pi, math.pi, false)
            ..close();
          canvas.drawPath(p, fill);
          canvas.drawPath(p, stroke);
          _label(canvas, 'r ($unit)', Offset(cx + r * 0.45, cy + 28));
        }
        break;

      case VolumeShape.triangularPrism:
        final p1 = Path()
          ..moveTo(cx - 56, cy + 32)
          ..lineTo(cx + 8, cy + 32)
          ..lineTo(cx - 24, cy - 22)
          ..close();
        final p2 = p1.shift(const Offset(42, -16));
        canvas.drawPath(p2, fill);
        canvas.drawPath(p1, fill);
        canvas.drawPath(p2, stroke);
        canvas.drawPath(p1, stroke);
        canvas.drawLine(
          Offset(cx - 24, cy - 22),
          Offset(cx + 18, cy - 38),
          stroke,
        );
        canvas.drawLine(
          Offset(cx + 8, cy + 32),
          Offset(cx + 50, cy + 16),
          stroke,
        );
        _label(canvas, 'Base × L ($unit)', Offset(cx, cy + 46));
        break;

      case VolumeShape.pyramid:
      case VolumeShape.frustumPyramid:
        final base = Path()
          ..moveTo(cx - 52, cy + 34)
          ..lineTo(cx + 28, cy + 34)
          ..lineTo(cx + 56, cy + 14)
          ..lineTo(cx - 24, cy + 14)
          ..close();
        canvas.drawPath(base, fill);
        canvas.drawPath(base, stroke);
        final apex = Offset(cx + 2, cy - 42);
        canvas.drawLine(apex, Offset(cx - 52, cy + 34), stroke);
        canvas.drawLine(apex, Offset(cx + 28, cy + 34), stroke);
        canvas.drawLine(apex, Offset(cx + 56, cy + 14), stroke);
        _label(
          canvas,
          'H ($unit)',
          Offset(cx + 18, cy - 8),
          color: AppColors.warning,
        );
        break;
    }
  }

  @override
  bool shouldRepaint(covariant VolumeShapePainter oldDelegate) =>
      oldDelegate.shape != shape || oldDelegate.unit != unit;
}

class DiagonalModePainter extends CustomPainter {
  DiagonalModePainter({required this.mode, required this.unit});

  final DiagonalMode mode;
  final String unit;

  @override
  void paint(Canvas canvas, Size size) {
    final areaShape = switch (mode) {
      DiagonalMode.rectangle => AreaShape.rectangle,
      DiagonalMode.square => AreaShape.square,
      DiagonalMode.cuboidSpace => null,
      DiagonalMode.triangleSas => AreaShape.triangle,
    };
    if (areaShape != null) {
      AreaShapePainter(shape: areaShape, unit: unit).paint(canvas, size);
    } else {
      VolumeShapePainter(
        shape: VolumeShape.cuboid,
        unit: unit,
      ).paint(canvas, size);
    }
  }

  @override
  bool shouldRepaint(covariant DiagonalModePainter oldDelegate) =>
      oldDelegate.mode != mode || oldDelegate.unit != unit;
}

void _drawDashed(Canvas canvas, Offset p1, Offset p2, Paint paint) {
  const dash = 5.0;
  const gap = 4.0;
  final dx = p2.dx - p1.dx;
  final dy = p2.dy - p1.dy;
  final dist = math.sqrt(dx * dx + dy * dy);
  if (dist <= 0) return;
  final ux = dx / dist;
  final uy = dy / dist;
  double t = 0;
  while (t < dist) {
    final end = math.min(t + dash, dist);
    canvas.drawLine(
      Offset(p1.dx + ux * t, p1.dy + uy * t),
      Offset(p1.dx + ux * end, p1.dy + uy * end),
      paint,
    );
    t += dash + gap;
  }
}

void _label(
  Canvas canvas,
  String text,
  Offset center, {
  Color color = AppColors.textSecondary,
}) {
  final tp = TextPainter(
    text: TextSpan(
      text: text,
      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: color),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  tp.paint(canvas, Offset(center.dx - tp.width / 2, center.dy - tp.height / 2));
}
