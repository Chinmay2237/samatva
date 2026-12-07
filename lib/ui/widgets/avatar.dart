import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../core/models.dart';
import '../../core/theme.dart';

class Avatar extends StatelessWidget {
  const Avatar({
    super.key,
    required this.name,
    this.colorIndex = 0,
    this.size = 44,
    this.ring = false,
    this.placeholder = false,
    this.borderColor,
  });

  final String name;
  final int colorIndex;
  final double size;
  final bool ring;
  final bool placeholder;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.avatar(colorIndex);
    return Container(
      width: size,
      height: size,
      padding: ring ? EdgeInsets.all(size * 0.055) : null,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: ring
            ? Border.all(
                color: borderColor ?? colors.first.withValues(alpha: 0.5),
                width: 1.4,
              )
            : null,
      ),
      child: Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: colors,
          ),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.20),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: colors.first.withValues(alpha: 0.22),
              blurRadius: size * 0.4,
              offset: Offset(0, size * 0.12),
            ),
          ],
        ),
        alignment: Alignment.center,
        child: Text(
          initials(name),
          style: TextStyle(
            fontFamily: 'Sora',
            fontSize: size * 0.34,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.4,
            color: Colors.white.withValues(alpha: 0.96),
            shadows: const [
              Shadow(color: Color(0x33000000), blurRadius: 4),
            ],
          ),
        ),
      ),
    );
  }
}

class AvatarStack extends StatelessWidget {
  const AvatarStack({
    super.key,
    required this.users,
    this.size = 26,
    this.max = 4,
    this.overlap = 0.35,
    this.ringColor = AppColors.bgCard,
  });

  final List<User> users;
  final double size;
  final int max;
  final double overlap;
  final Color ringColor;

  @override
  Widget build(BuildContext context) {
    final shown = users.take(max).toList();
    final extra = users.length - shown.length;
    final step = size * (1 - overlap);
    final total = shown.isEmpty
        ? 0.0
        : size + step * (shown.length - 1) + (extra > 0 ? step : 0);

    return SizedBox(
      width: total,
      height: size,
      child: Stack(
        children: [
          for (var i = 0; i < shown.length; i++)
            Positioned(
              left: i * step,
              child: Container(
                padding: const EdgeInsets.all(1.5),
                decoration: BoxDecoration(
                  color: ringColor,
                  shape: BoxShape.circle,
                ),
                child: Avatar(
                  name: shown[i].name,
                  colorIndex: shown[i].avatarColor,
                  size: size,
                ),
              ),
            ),
          if (extra > 0)
            Positioned(
              left: shown.length * step,
              child: Container(
                width: size,
                height: size,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: const Color(0xFF1A2436),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: ringColor,
                    width: 1.5,
                  ),
                ),
                child: Text(
                  '+$extra',
                  style: TextStyle(
                    fontSize: size * 0.32,
                    fontWeight: FontWeight.w800,
                    color: AppColors.inkSoft,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class CategoryBadge extends StatelessWidget {
  const CategoryBadge({
    super.key,
    required this.icon,
    required this.color,
    this.size = 42,
    this.iconSize,
  });

  final IconData icon;
  final Color color;
  final double size;
  final double? iconSize;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.34),
        color: color.withValues(alpha: 0.13),
        border: Border.all(color: color.withValues(alpha: 0.18)),
      ),
      alignment: Alignment.center,
      child: Icon(
        icon,
        size: iconSize ?? size * 0.46,
        color: color,
      ),
    );
  }
}
