import 'package:flutter/material.dart';

import '../../core/theme.dart';
import 'glass.dart';
import 'motion.dart';

class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    this.icon,
    this.onPressed,
    this.loading = false,
    this.expanded = true,
    this.height = 56,
    this.gradient,
    this.foreground,
    this.trailingArrow = false,
  });

  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final bool loading;
  final bool expanded;
  final double height;
  final Gradient? gradient;
  final Color? foreground;
  final bool trailingArrow;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !loading;
    final fg = foreground ?? const Color(0xFFFFFFFF);
    final content = AnimatedOpacity(
      duration: const Duration(milliseconds: 180),
      opacity: enabled || loading ? 1 : 0.55,
      child: Container(
        height: height,
        padding: const EdgeInsets.symmetric(horizontal: 22),
        decoration: BoxDecoration(
          color: gradient == null ? AppColors.mintDeep : null,
          gradient: gradient,
          borderRadius: BorderRadius.circular(6),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: Stack(
            children: [
              Center(
                child: loading
                    ? SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: fg,
                        ),
                      )
                    : Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (icon != null) ...[
                            Icon(icon, size: 20, color: fg),
                            const SizedBox(width: 9),
                          ],
                          Flexible(
                            child: Text(
                              label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.1,
                                color: fg,
                              ),
                            ),
                          ),
                          if (trailingArrow) ...[
                            const SizedBox(width: 10),
                            Icon(Icons.arrow_forward_rounded,
                                size: 19, color: fg),
                          ],
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );

    final button = ScaleTap(
      onTap: enabled ? onPressed : null,
      child: content,
    );

    return expanded ? SizedBox(width: double.infinity, child: button) : button;
  }
}

class SecondaryButton extends StatelessWidget {
  const SecondaryButton({
    super.key,
    required this.label,
    this.icon,
    this.onPressed,
    this.expanded = true,
    this.height = 52,
    this.accent,
  });

  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final bool expanded;
  final double height;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final color = accent ?? AppColors.ink;
    final button = ScaleTap(
      onTap: onPressed,
      child: Glass(
        radius: 6,
        borderColor: AppColors.glassBorder,
        child: Container(
          height: height,
          padding: const EdgeInsets.symmetric(horizontal: 18),
          alignment: Alignment.center,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 18, color: color),
                const SizedBox(width: 8),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    return expanded ? SizedBox(width: double.infinity, child: button) : button;
  }
}

class GlassIconButton extends StatelessWidget {
  const GlassIconButton({
    super.key,
    required this.icon,
    this.onTap,
    this.size = 44,
    this.iconSize = 20,
    this.badge = false,
    this.tooltip,
  });

  final IconData icon;
  final VoidCallback? onTap;
  final double size;
  final double iconSize;
  final bool badge;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final button = ScaleTap(
      onTap: onTap,
      scale: 0.92,
      child: Glass(
        radius: size * 0.34,
        blur: 12,
        borderColor: Colors.white.withValues(alpha: 0.12),
        child: SizedBox(
          width: size,
          height: size,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Icon(icon, size: iconSize, color: AppColors.ink),
              if (badge)
                Positioned(
                  top: size * 0.27,
                  right: size * 0.27,
                  child: Container(
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(
                      color: AppColors.coral,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
    return tooltip == null ? button : Tooltip(message: tooltip!, child: button);
  }
}

class GradientCircleButton extends StatelessWidget {
  const GradientCircleButton({
    super.key,
    required this.icon,
    this.onTap,
    this.size = 54,
    this.iconSize = 26,
  });

  final IconData icon;
  final VoidCallback? onTap;
  final double size;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    return ScaleTap(
      onTap: onTap,
      scale: 0.94,
      child: Container(
        width: size,
        height: size,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.mintDeep,
        ),
        child: Center(
          child: Icon(
            icon,
            size: iconSize,
            color: Colors.white,
          ),
        ),
      ),
    );
  }
}

class TextArrowButton extends StatelessWidget {
  const TextArrowButton({
    super.key,
    required this.label,
    this.onTap,
    this.color,
  });

  final String label;
  final VoidCallback? onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final tint = color ?? AppColors.mint;
    return ScaleTap(
      onTap: onTap,
      haptics: false,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: tint,
              ),
            ),
            const SizedBox(width: 4),
            Icon(Icons.arrow_forward_rounded, size: 15, color: tint),
          ],
        ),
      ),
    );
  }
}

class SegmentedGlass<T> extends StatelessWidget {
  const SegmentedGlass({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
    this.height = 42,
    this.compact = false,
  });

  final List<SegmentOption<T>> options;
  final T selected;
  final ValueChanged<T> onChanged;
  final double height;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Glass(
      radius: 6,
      padding: const EdgeInsets.all(4),
      borderColor: AppColors.glassBorder,
      child: Row(
        children: [
          for (final option in options)
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onChanged(option.value),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 240),
                  curve: Curves.easeOutCubic,
                  height: height - 8,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(4),
                    color: option.value == selected
                        ? AppColors.mintDeep
                        : null,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (option.icon != null) ...[
                        Icon(
                          option.icon,
                          size: compact ? 14 : 15,
                          color: option.value == selected
                              ? AppColors.ink
                              : AppColors.inkDim,
                        ),
                        if (!compact) const SizedBox(width: 6),
                      ],
                      if (option.label != null)
                        Flexible(
                          child: Text(
                            option.label!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: compact ? 12 : 12.5,
                              fontWeight: option.value == selected
                                  ? FontWeight.w800
                                  : FontWeight.w600,
                              color: option.value == selected
                                  ? AppColors.ink
                                  : AppColors.inkDim,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class SegmentOption<T> {
  const SegmentOption({required this.value, this.label, this.icon});

  final T value;
  final String? label;
  final IconData? icon;
}
