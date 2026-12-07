import 'package:flutter/material.dart';

import '../../app.dart';
import '../../core/api.dart';
import '../../core/models.dart';
import '../../core/theme.dart';
import 'add_expense_screen.dart';
import '../widgets/aurora_background.dart';
import '../widgets/buttons.dart';
import '../widgets/common.dart';
import '../widgets/glass.dart';
import '../widgets/motion.dart';
import 'activity_view.dart';
import 'groups_view.dart';
import 'home_view.dart';
import 'new_group_screen.dart';
import 'profile_view.dart';

class ShellScreen extends StatefulWidget {
  const ShellScreen({super.key});

  @override
  State<ShellScreen> createState() => _ShellScreenState();
}

class _ShellScreenState extends State<ShellScreen> {
  int _index = 0;

  void _go(int index) {
    if (index == _index) return;
    setState(() => _index = index);
  }

  Future<void> _quickAdd() async {
    final store = AppScope.read(context);
    final groups = store.home?.groups ?? const <TripGroup>[];
    if (groups.isEmpty) {
      final created = await startNewGroup(context);
      if (created != null && mounted) {
        await openAddExpense(context, created);
      }
      return;
    }
    final choice = await showGroupPicker(context, groups);
    if (choice == null || !mounted) return;
    try {
      final detail = await store.fetchGroup(choice.id);
      if (!mounted) return;
      await openAddExpense(context, detail);
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.message, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: AuroraBackground(
        child: SafeArea(
          bottom: false,
          child: IndexedStack(
            index: _index,
            children: [
              HomeView(
                onOpenGroups: () => _go(1),
                onOpenProfile: () => _go(3),
                onOpenActivity: () => _go(2),
              ),
              const GroupsView(),
              const ActivityView(),
              const ProfileView(),
            ],
          ),
        ),
      ),
      bottomNavigationBar: _GlassNav(
        index: _index,
        onSelect: _go,
        onAdd: _quickAdd,
      ),
    );
  }
}

class _GlassNav extends StatelessWidget {
  const _GlassNav({
    required this.index,
    required this.onSelect,
    required this.onAdd,
  });

  final int index;
  final ValueChanged<int> onSelect;
  final VoidCallback onAdd;

  static const _items = <({IconData icon, IconData active, String label})>[
    (
      icon: Icons.home_outlined,
      active: Icons.home_rounded,
      label: 'Home',
    ),
    (
      icon: Icons.explore_outlined,
      active: Icons.explore_rounded,
      label: 'Circles',
    ),
    (
      icon: Icons.bolt_outlined,
      active: Icons.bolt_rounded,
      label: 'Activity',
    ),
    (
      icon: Icons.person_outline_rounded,
      active: Icons.person_rounded,
      label: 'You',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(14, 0, 14, 10 + bottom * 0.4),
      child: SizedBox(
        height: 74,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.bottomCenter,
          children: [
            Glass(
              radius: 26,
              blur: 26,
              borderColor: Colors.white.withValues(alpha: 0.11),
              shadows: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.45),
                  blurRadius: 40,
                  offset: const Offset(0, 14),
                ),
              ],
              child: SizedBox(
                height: 66,
                child: Row(
                  children: [
                    _item(0),
                    _item(1),
                    const SizedBox(width: 62),
                    _item(2),
                    _item(3),
                  ],
                ),
              ),
            ),
            Positioned(
              top: -18,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  GradientCircleButton(
                    icon: Icons.add_rounded,
                    size: 58,
                    iconSize: 28,
                    onTap: onAdd,
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'LOG',
                    style: TextStyle(
                      fontSize: 8.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.2,
                      color: AppColors.inkDim,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _item(int i) {
    final selected = index == i;
    final item = _items[i];
    return Expanded(
      child: Semantics(
        selected: selected,
        button: true,
        label: item.label,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => onSelect(i),
          child: SizedBox(
            height: 66,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 13,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    color: selected
                        ? AppColors.mint.withValues(alpha: 0.12)
                        : Colors.transparent,
                  ),
                  child: Icon(
                    selected ? item.active : item.icon,
                    size: 20,
                    color:
                        selected ? AppColors.mint : AppColors.inkFaint,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  item.label,
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight:
                        selected ? FontWeight.w800 : FontWeight.w600,
                    letterSpacing: 0.2,
                    color: selected ? AppColors.ink : AppColors.inkFaint,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Bottom sheet used by the global add button: pick a circle, then log.
Future<TripGroup?> showGroupPicker(
  BuildContext context,
  List<TripGroup> groups,
) {
  return showModalBottomSheet<TripGroup>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    barrierColor: const Color(0xB3000000),
    builder: (sheetContext) => Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
      ),
      child: Align(
        alignment: Alignment.bottomCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 600,
            maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.8,
          ),
          child: Glass(
            radius: 30,
            blur: 28,
            borderColor: Colors.white.withValues(alpha: 0.12),
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(height: 10),
                  Container(
                    width: 38,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.fromLTRB(22, 18, 22, 4),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Log an expense',
                        style: TextStyle(
                          fontFamily: 'Sora',
                          fontSize: 19,
                          fontWeight: FontWeight.w600,
                          color: AppColors.ink,
                        ),
                      ),
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.fromLTRB(22, 0, 22, 8),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Which circle is this for?',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.inkDim,
                        ),
                      ),
                    ),
                  ),
                  Flexible(
                    child: ListView.separated(
                      shrinkWrap: true,
                      padding: const EdgeInsets.fromLTRB(16, 6, 16, 18),
                      itemCount: groups.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (context, i) {
                        final group = groups[i];
                        return ScaleTap(
                          onTap: () =>
                              Navigator.of(sheetContext).pop(group),
                          child: Glass(
                            radius: 16,
                            blur: 0,
                            tint: AppColors.coverAccent(group.cover),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            child: Row(
                              children: [
                                Text(
                                  group.emoji,
                                  style: const TextStyle(fontSize: 22),
                                ),
                                const SizedBox(width: 11),
                                Expanded(
                                  child: Text(
                                    group.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.ink,
                                    ),
                                  ),
                                ),
                                const Icon(
                                  Icons.chevron_right_rounded,
                                  size: 18,
                                  color: AppColors.inkFaint,
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
