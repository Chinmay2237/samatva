import 'package:flutter/material.dart';

import '../../core/theme.dart';

class SamatvaMark extends StatelessWidget {
  const SamatvaMark({super.key, this.size = 44, this.glow = true});

  final double size;
  final bool glow;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.31),
        gradient: AppColors.brandGradient,
        boxShadow: glow
            ? [
                BoxShadow(
                  color: AppColors.mint.withValues(alpha: 0.30),
                  blurRadius: size * 0.55,
                  offset: Offset(0, size * 0.20),
                ),
                BoxShadow(
                  color: AppColors.iris.withValues(alpha: 0.22),
                  blurRadius: size * 0.7,
                  offset: Offset(0, size * 0.05),
                ),
              ]
            : null,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(size * 0.31),
        child: Stack(
          children: [
            Positioned(
              left: -size * 0.2,
              top: -size * 0.28,
              child: Container(
                width: size * 0.85,
                height: size * 0.85,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      Colors.white.withValues(alpha: 0.42),
                      Colors.white.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
            CustomPaint(
              size: Size.square(size),
              painter: _MarkPainter(),
            ),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(size * 0.31),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.22),
                    width: 1,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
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
