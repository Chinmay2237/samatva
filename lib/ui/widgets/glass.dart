import 'package:flutter/material.dart';

import '../../core/theme.dart';

/// Flat bordered panel in the VS Code style: solid #252526 fill, a 1px
/// #3C3C3C border, small radius, no blur, no shadow. The [blur] and
/// [radius] parameters are kept for call-site compatibility — radius is
/// clamped to 10 to keep corners tight and utilitarian.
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
    final effectiveRadius = radius.clamp(0.0, 10.0);
    final decoration = BoxDecoration(
      color: gradient == null && tint == null ? AppColors.bgLift : null,
      gradient: gradient ??
          (tint == null
              ? null
              : LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    tint!.withValues(alpha: 0.20),
                    tint!.withValues(alpha: 0.07),
                  ],
                )),
      borderRadius: BorderRadius.circular(effectiveRadius),
      border: Border.all(
        color: borderColor ?? AppColors.glassBorder,
        width: borderWidth,
      ),
      boxShadow: shadows,
    );

    return Container(
      margin: margin,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(effectiveRadius),
        clipBehavior: clipBehavior,
        child: Container(
          decoration: decoration,
          padding: padding,
          child: child,
        ),
      ),
    );
  }
}

/// Formerly a glowing hero card; now simply a flat panel (kept as a
/// pass-through so existing call sites stay unchanged).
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
      padding: EdgeInsets.zero,
      child: Padding(padding: padding, child: child),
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
