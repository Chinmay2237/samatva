import 'package:flutter/material.dart';

import '../../core/theme.dart';

/// Flat backdrop (VS Code editor #1E1E1E). Deliberately plain — no
/// gradients, blooms or animation. Borders and surface tones do the work.
class AuroraBackground extends StatelessWidget {
  const AuroraBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) =>
      ColoredBox(color: AppColors.bg, child: child);
}
