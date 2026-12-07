import 'dart:ui';

import 'package:flutter/material.dart';

import '../../core/theme.dart';

/// Frosted glass surface. Set [blur] to 0 for list rows where a real
/// backdrop blur would be too expensive on low-end phones.
class Glass extends StatelessWidget {
  const Glass({
    super.key,
    required this.child,
    this.padding,
    this.margin,
    this.radius = 24,
    this.blur = 16,
    this.tint,
    this.gradient,
    this.borderColor,
    this.borderWidth = 1,
    this.shadows,
    this.clipBehavior = Clip.antiAlias,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double radius;
  final double blur;
  final Color? tint;
  final Gradient? gradient;
  final Color? borderColor;
  final double borderWidth;
  final List<BoxShadow>? shadows;
  final Clip clipBehavior;

  @override
  Widget build(BuildContext context) {
    final fill = gradient ??
        LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: tint == null
              ? const [AppColors.glassTop, AppColors.glassBottom]
              : [
                  tint!.withValues(alpha: 0.20),
                  tint!.withValues(alpha: 0.05),
                ],
        );

    final decoration = BoxDecoration(
      gradient: fill,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(
        color: borderColor ?? Colors.white.withValues(alpha: 0.10),
        width: borderWidth,
      ),
      boxShadow: shadows ??
          [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.28),
              blurRadius: 32,
              offset: const Offset(0, 16),
            ),
          ],
    );

    Widget surface = Container(
      decoration: decoration,
      padding: padding,
      child: child,
    );

    if (blur > 0) {
      surface = BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: surface,
      );
    }

    return Container(
      margin: margin,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        clipBehavior: clipBehavior,
        child: surface,
      ),
    );
  }
}

/// A top-lit glass highlight, handy for hero cards.
class GlassSheen extends StatelessWidget {
  const GlassSheen({
    super.key,
    required this.child,
    this.radius = 26,
    this.accent = AppColors.mint,
    this.padding = const EdgeInsets.all(22),
  });

  final Widget child;
  final double radius;
  final Color accent;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return Glass(
      radius: radius,
      blur: 18,
      borderColor: accent.withValues(alpha: 0.18),
      padding: EdgeInsets.zero,
      shadows: [
        BoxShadow(
          color: accent.withValues(alpha: 0.10),
          blurRadius: 46,
          offset: const Offset(0, 22),
        ),
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.35),
          blurRadius: 24,
          offset: const Offset(0, 12),
        ),
      ],
      child: Stack(
        children: [
          Positioned(
            top: -40,
            right: -30,
            child: IgnorePointer(
              child: Container(
                width: 180,
                height: 180,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      accent.withValues(alpha: 0.28),
                      accent.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Padding(padding: padding, child: child),
        ],
      ),
    );
  }
}

class GlassDivider extends StatelessWidget {
  const GlassDivider({super.key, this.opacity = 0.08, this.height = 1});

  final double opacity;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      color: Colors.white.withValues(alpha: opacity),
    );
  }
}
