import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../widgets/aurora_background.dart';
import '../widgets/logo.dart';
import '../widgets/motion.dart';

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final markSize = width.clamp(320, 640) * 0.155;

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: AuroraBackground(
        child: Stack(
          children: [
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0.6, end: 1),
                    duration: const Duration(milliseconds: 1000),
                    curve: Curves.easeOutBack,
                    builder: (context, value, child) => Transform.scale(
                      scale: value,
                      child: Opacity(
                        opacity: value.clamp(0.0, 1.0),
                        child: child,
                      ),
                    ),
                    child: SamatvaMark(size: markSize),
                  ),
                  const SizedBox(height: 22),
                  const Reveal(
                    delay: Duration(milliseconds: 220),
                    child: SamatvaWordmark(size: 34, showTagline: true),
                  ),
                  const SizedBox(height: 40),
                  const Reveal(
                    delay: Duration(milliseconds: 420),
                    child: _BootLine(),
                  ),
                ],
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 34 + MediaQuery.paddingOf(context).bottom,
              child: const Center(
                child: Text(
                  'EVERY RUPEE, ACCOUNTED FOR',
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 2.6,
                    color: AppColors.inkFaint,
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

class _BootLine extends StatefulWidget {
  const _BootLine();

  @override
  State<_BootLine> createState() => _BootLineState();
}

class _BootLineState extends State<_BootLine>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduce) {
      return Container(
        width: 84,
        height: 3,
        decoration: BoxDecoration(
          color: AppColors.mint.withValues(alpha: 0.25),
          borderRadius: BorderRadius.circular(3),
        ),
      );
    }
    return SizedBox(
      width: 84,
      height: 3,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(3),
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            return Stack(
              children: [
                Container(color: AppColors.glassBorder),
                Align(
                  alignment: Alignment(
                    -1 + _controller.value * 2,
                    0,
                  ),
                  child: FractionallySizedBox(
                    widthFactor: 0.42,
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            AppColors.mint.withValues(alpha: 0.0),
                            AppColors.mint,
                            AppColors.mint.withValues(alpha: 0.0),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
