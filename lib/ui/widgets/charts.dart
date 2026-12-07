import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/categories.dart';
import '../../core/format.dart';
import '../../core/models.dart';
import '../../core/theme.dart';
import 'avatar.dart';

class DailyBars extends StatelessWidget {
  const DailyBars({
    super.key,
    required this.days,
    this.height = 78,
    this.accent = AppColors.mint,
    this.showLabels = true,
  });

  final List<DayTotal> days;
  final double height;
  final Color accent;
  final bool showLabels;

  @override
  Widget build(BuildContext context) {
    final values = days.map((d) => d.amountCents).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 900),
          curve: Curves.easeOutCubic,
          builder: (context, progress, _) {
            return SizedBox(
              height: height,
              width: double.infinity,
              child: CustomPaint(
                painter: _BarPainter(
                  values: values,
                  progress: progress,
                  accent: accent,
                ),
              ),
            );
          },
        ),
        if (showLabels) ...[
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                days.length > 1 ? '14 days ago' : 'Today',
                style: const TextStyle(
                  fontSize: 10.5,
                  color: AppColors.inkFaint,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                'Today',
                style: TextStyle(
                  fontSize: 10.5,
                  color: AppColors.inkFaint.withValues(alpha: 0.9),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _BarPainter extends CustomPainter {
  _BarPainter({
    required this.values,
    required this.progress,
    required this.accent,
  });

  final List<int> values;
  final double progress;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;
    final maxValue = values.fold<int>(1, (a, b) => math.max(a, b));
    final gap = size.width / values.length * 0.36;
    final barWidth =
        (size.width - gap * (values.length - 1)) / values.length;
    final radius = Radius.circular(barWidth / 2);

    final grid = Paint()
      ..color = Colors.white.withValues(alpha: 0.045)
      ..strokeWidth = 1;
    for (var i = 1; i <= 2; i++) {
      final y = size.height * (1 - i / 3);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }

    for (var i = 0; i < values.length; i++) {
      final x = i * (barWidth + gap);
      final track = RRect.fromRectAndRadius(
        Rect.fromLTWH(x, 0, barWidth, size.height),
        radius,
      );
      canvas.drawRRect(
        track,
        Paint()..color = Colors.white.withValues(alpha: 0.030),
      );

      final ratio = values[i] / maxValue;
      final targetHeight =
          math.max(values[i] == 0 ? 0.0 : 4.0, size.height * ratio);
      final h = targetHeight * progress;
      if (h <= 0) continue;
      final rect = Rect.fromLTWH(x, size.height - h, barWidth, h);
      final shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          accent.withValues(alpha: 0.95),
          accent.withValues(alpha: 0.28),
        ],
      ).createShader(rect);
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, radius),
        Paint()..shader = shader,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _BarPainter old) =>
      old.progress != progress ||
      old.values != values ||
      old.accent != accent;
}

class DonutChart extends StatelessWidget {
  const DonutChart({
    super.key,
    required this.items,
    required this.totalCents,
    this.size = 168,
    this.stroke = 18,
    this.currency = 'INR',
    this.centerTitle,
    this.centerValue,
  });

  final List<CategoryTotal> items;
  final int totalCents;
  final double size;
  final double stroke;
  final String currency;
  final String? centerTitle;
  final String? centerValue;

  @override
  Widget build(BuildContext context) {
    final colors = items
        .map((item) => categoryOf(item.category).color)
        .toList(growable: false);
    return SizedBox(
      width: size,
      height: size,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 1000),
        curve: Curves.easeOutCubic,
        builder: (context, progress, _) {
          return Stack(
            alignment: Alignment.center,
            children: [
              CustomPaint(
                size: Size.square(size),
                painter: _DonutPainter(
                  values: items.map((e) => e.amountCents).toList(),
                  colors: colors,
                  total: totalCents,
                  stroke: stroke,
                  progress: progress,
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    centerTitle ?? 'Total',
                    style: const TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.1,
                      color: AppColors.inkDim,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    centerValue ?? money(totalCents, currency: currency),
                    style: AppText.number.copyWith(fontSize: size * 0.145),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  _DonutPainter({
    required this.values,
    required this.colors,
    required this.total,
    required this.stroke,
    required this.progress,
  });

  final List<int> values;
  final List<Color> colors;
  final int total;
  final double stroke;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final center = rect.center;
    final radius = (size.width - stroke) / 2;

    final trackPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = Colors.white.withValues(alpha: 0.05);
    canvas.drawCircle(center, radius, trackPaint);

    if (total <= 0 || values.isEmpty) return;

    final gap = 0.035;
    var start = -math.pi / 2;
    for (var i = 0; i < values.length; i++) {
      if (values[i] <= 0) continue;
      final sweep = (values[i] / total) * (math.pi * 2) * progress;
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round
        ..color = colors[i % colors.length];
      final drawSweep = math.max(0.0, sweep - gap);
      if (drawSweep > 0.005) {
        canvas.drawArc(
          Rect.fromCircle(center: center, radius: radius),
          start + gap / 2,
          drawSweep,
          false,
          paint,
        );
      }
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter old) =>
      old.progress != progress || old.values != values || old.total != total;
}

class ProgressRing extends StatelessWidget {
  const ProgressRing({
    super.key,
    required this.value,
    this.size = 112,
    this.stroke = 10,
    this.child,
    this.colors = const [AppColors.mint, AppColors.iris],
    this.trackColor,
  });

  final double value;
  final double size;
  final double stroke;
  final Widget? child;
  final List<Color> colors;
  final Color? trackColor;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: value.clamp(0.0, 1.0)),
        duration: const Duration(milliseconds: 900),
        curve: Curves.easeOutCubic,
        builder: (context, animated, _) {
          return Stack(
            alignment: Alignment.center,
            children: [
              CustomPaint(
                size: Size.square(size),
                painter: _RingPainter(
                  value: animated,
                  stroke: stroke,
                  colors: colors,
                  trackColor: trackColor ?? Colors.white.withValues(alpha: 0.06),
                ),
              ),
              ?child,
            ],
          );
        },
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.value,
    required this.stroke,
    required this.colors,
    required this.trackColor,
  });

  final double value;
  final double stroke;
  final List<Color> colors;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = (size.width - stroke) / 2;
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..color = trackColor,
    );
    if (value <= 0) return;
    final rect = Rect.fromCircle(center: center, radius: radius);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..shader = SweepGradient(
        startAngle: -math.pi / 2,
        endAngle: math.pi * 1.5,
        colors: [...colors, colors.first],
        transform: const GradientRotation(-math.pi / 2),
      ).createShader(rect);
    canvas.drawArc(rect, -math.pi / 2, math.pi * 2 * value, false, paint);
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) =>
      old.value != value || old.colors != colors;
}

class CategoryBarRow extends StatelessWidget {
  const CategoryBarRow({
    super.key,
    required this.category,
    required this.amountCents,
    required this.fraction,
    this.currency = 'INR',
    this.trailing,
  });

  final String category;
  final int amountCents;
  final double fraction;
  final String currency;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final meta = categoryOf(category);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          CategoryBadge(
            icon: meta.icon,
            color: meta.color,
            size: 36,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        meta.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.inkSoft,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      money(amountCents, currency: currency),
                      style: TextStyle(
                        fontFamily: 'Sora',
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: meta.color,
                      ),
                    ),
                    ?trailing,
                  ],
                ),
                const SizedBox(height: 7),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: fraction.clamp(0.0, 1.0)),
                    duration: const Duration(milliseconds: 800),
                    curve: Curves.easeOutCubic,
                    builder: (context, value, _) {
                      return Stack(
                        children: [
                          Container(
                            height: 5,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.05),
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                          FractionallySizedBox(
                            widthFactor: value,
                            child: Container(
                              height: 5,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(4),
                                gradient: LinearGradient(
                                  colors: [
                                    meta.color,
                                    meta.color.withValues(alpha: 0.45),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
