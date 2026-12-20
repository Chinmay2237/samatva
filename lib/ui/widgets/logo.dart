import 'package:flutter/material.dart';

import '../../core/theme.dart';

class SamatvaMark extends StatelessWidget {
  const SamatvaMark({super.key, this.size = 44, this.glow = true, this.heroTag});

  final double size;
  final bool glow;
  final Object? heroTag;

  @override
  Widget build(BuildContext context) {
    final mark = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.20),
        color: AppColors.mintDeep,
      ),
      child: CustomPaint(
        size: Size.square(size),
        painter: _MarkPainter(),
      ),
    );
    if (heroTag == null) return mark;
    return Hero(
      tag: heroTag!,
      child: Material(type: MaterialType.transparency, child: mark),
    );
  }
}

class _MarkPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final slash = Paint()
      ..color = Colors.white.withValues(alpha: 0.92)
      ..strokeWidth = size.width * 0.085
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(size.width * 0.27, size.height * 0.73),
      Offset(size.width * 0.73, size.height * 0.27),
      slash,
    );

    final dot = Paint()..color = Colors.white.withValues(alpha: 0.95);
    canvas.drawCircle(
      Offset(size.width * 0.70, size.height * 0.70),
      size.width * 0.075,
      dot,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class SamatvaWordmark extends StatelessWidget {
  const SamatvaWordmark({
    super.key,
    this.size = 26,
    this.showTagline = false,
    this.tagline,
  });

  final double size;
  final bool showTagline;
  final String? tagline;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(
              'Samatva',
              style: TextStyle(
                fontFamily: 'Sora',
                fontSize: size,
                fontWeight: FontWeight.w600,
                letterSpacing: -1,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(width: 1),
            Padding(
              padding: EdgeInsets.only(bottom: size * 0.18),
              child: Container(
                width: size * 0.16,
                height: size * 0.16,
                decoration: const BoxDecoration(
                  color: AppColors.mint,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ],
        ),
        if (showTagline) ...[
          const SizedBox(height: 6),
          Text(
            tagline ?? 'Shared money, in balance.',
            style: TextStyle(
              fontSize: size * 0.44,
              color: AppColors.inkDim,
              fontWeight: FontWeight.w500,
              letterSpacing: 0.1,
            ),
          ),
        ],
      ],
    );
  }
}
