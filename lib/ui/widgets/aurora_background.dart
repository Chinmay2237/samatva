import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme.dart';

/// The living backdrop used across Samatva: deep midnight with slow,
/// low-saturation aurora blooms. Cheap to paint (no image assets) and it
/// respects the OS "reduce motion" setting.
class AuroraBackground extends StatefulWidget {
  const AuroraBackground({super.key, required this.child});

  final Widget child;

  @override
  State<AuroraBackground> createState() => _AuroraBackgroundState();
}

class _AuroraBackgroundState extends State<AuroraBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 32),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduceMotion) {
      _controller.stop();
      _controller.value = 0.35;
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.bg,
      child: Stack(
        fit: StackFit.expand,
        children: [
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFF070B14), Color(0xFF04070C)],
              ),
            ),
          ),
          RepaintBoundary(
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, _) => CustomPaint(
                painter: _AuroraPainter(_controller.value),
              ),
            ),
          ),
          const IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment(0, -0.2),
                  radius: 1.1,
                  colors: [Colors.transparent, Color(0x66000000)],
                  stops: [0.55, 1],
                ),
              ),
            ),
          ),
          widget.child,
        ],
      ),
    );
  }
}

class _AuroraPainter extends CustomPainter {
  _AuroraPainter(this.t);

  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    void bloom(Offset center, double radius, Color color, double strength) {
      final shader = RadialGradient(
        colors: [
          color.withValues(alpha: strength),
          color.withValues(alpha: strength * 0.35),
          color.withValues(alpha: 0),
        ],
        stops: const [0, 0.48, 1],
      ).createShader(Rect.fromCircle(center: center, radius: radius));
      canvas.drawCircle(center, radius, Paint()..shader = shader);
    }

    final tau = math.pi * 2;
    final w = size.width;
    final h = size.height;

    bloom(
      Offset(
        w * (0.16 + 0.05 * math.sin(t * tau)),
        h * (0.11 + 0.035 * math.cos(t * tau * 0.8)),
      ),
      w * 0.72,
      AppColors.mint,
      0.20,
    );
    bloom(
      Offset(
        w * (0.94 + 0.04 * math.cos(t * tau * 0.7)),
        h * (0.30 + 0.05 * math.sin(t * tau * 0.9)),
      ),
      w * 0.62,
      AppColors.iris,
      0.22,
    );
    bloom(
      Offset(
        w * (0.12 + 0.05 * math.cos(t * tau * 0.6)),
        h * (0.92 + 0.04 * math.sin(t * tau)),
      ),
      w * 0.68,
      AppColors.coral,
      0.13,
    );
    bloom(
      Offset(
        w * (0.78 + 0.06 * math.sin(t * tau * 0.5)),
        h * 0.98,
      ),
      w * 0.55,
      AppColors.sky,
      0.10,
    );
  }

  @override
  bool shouldRepaint(covariant _AuroraPainter oldDelegate) =>
      oldDelegate.t != t;
}

/// Very subtle frosted grid used behind hero cards.
class GlassGridPainter extends CustomPainter {
  const GlassGridPainter({this.opacity = 0.04});

  final double opacity;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: opacity)
      ..strokeWidth = 1;
    const gap = 28.0;
    for (var x = 0.0; x < size.width; x += gap) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (var y = 0.0; y < size.height; y += gap) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
