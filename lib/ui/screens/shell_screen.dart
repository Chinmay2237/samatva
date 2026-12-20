import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app.dart';
import '../../core/api.dart';
import '../../core/models.dart';
import '../../core/theme.dart';
import 'add_expense_screen.dart';
import '../widgets/aurora_background.dart';
import '../widgets/buttons.dart';
import '../widgets/common.dart';
import '../widgets/glass.dart';
import '../widgets/logo.dart';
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
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        systemNavigationBarColor: AppColors.bgLift,
        systemNavigationBarIconBrightness: Brightness.light,
        systemNavigationBarDividerColor: AppColors.glassBorder,
      ),
      child: Scaffold(
        backgroundColor: AppColors.bg,
        body: LayoutBuilder(
          builder: (context, constraints) {
            final pages = IndexedStack(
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
            );
            if (constraints.maxWidth >= 900) {
              return Row(
                children: [
                  _SideNav(index: _index, onSelect: _go, onAdd: _quickAdd),
                  Expanded(
                    child: AuroraBackground(
                      child: SafeArea(child: pages),
                    ),
                  ),
                ],
              );
            }
            return AuroraBackground(
              child: SafeArea(bottom: false, child: pages),
            );
          },
        ),
        bottomNavigationBar: LayoutBuilder(
          builder: (context, constraints) => constraints.maxWidth >= 900
              ? const SizedBox.shrink()
              : _GlassNav(
                  index: _index,
                  onSelect: _go,
                  onAdd: _quickAdd,
                ),
        ),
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

  static const items = <({IconData icon, IconData active, String label})>[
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
    // Native OS gesture area is respected; only elevated content gets inset.
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;
    final compact = MediaQuery.sizeOf(context).width < 360;

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.bgLift,
        border: Border(top: BorderSide(color: AppColors.glassBorder, width: 1)),
      ),
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SizedBox(
        height: compact ? 68 : 72,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Row(
              children: [
                _item(0),
                _item(1),
                const SizedBox(width: 64),
                _item(2),
                _item(3),
              ],
            ),
            Positioned(
              top: 6,
              child: Tooltip(
                message: 'Log an expense',
                child: GradientCircleButton(
                  icon: Icons.add_rounded,
                  size: compact ? 50 : 54,
                  iconSize: 26,
                  onTap: onAdd,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _item(int i) {
    final selected = index == i;
    final item = items[i];
    return Expanded(
      child: Semantics(
        selected: selected,
        button: true,
        label: item.label,
        child: InkWell(
          onTap: () => onSelect(i),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOutCubic,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  color: selected
                      ? AppColors.mint.withValues(alpha: 0.10)
                      : Colors.transparent,
                ),
                child: Icon(
                  selected ? item.active : item.icon,
                  size: 22,
                  color: selected ? AppColors.mint : AppColors.inkDim,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                item.label,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected ? AppColors.ink : AppColors.inkDim,
                ),
              ),
            ],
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
            borderColor: AppColors.glassBorder,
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
                      color: AppColors.glassBorder,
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

/// Desktop/tablet-style ([NavigationRail]) navigation for wide screens —
/// a macOS-like source-list experience.
class _SideNav extends StatelessWidget {
  const _SideNav({
    required this.index,
    required this.onSelect,
    required this.onAdd,
  });

  final int index;
  final ValueChanged<int> onSelect;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final items = _GlassNav.items;
    return Container(
      width: 116,
      color: AppColors.bgLift,
      child: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 18),
            SamatvaMark(size: 36),
            const SizedBox(height: 28),
            for (var i = 0; i < items.length; i++)
              _RailItem(
                item: items[i],
                selected: index == i,
                onTap: () => onSelect(i),
              ),
            const Spacer(),
            Padding(
              padding: const EdgeInsets.all(12),
              child: GradientCircleButton(
                icon: Icons.add_rounded,
                size: 46,
                iconSize: 24,
                onTap: onAdd,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RailItem extends StatelessWidget {
  const _RailItem({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final ({IconData icon, IconData active, String label}) item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected ? AppColors.mint.withValues(alpha: 0.12) : null,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Column(
            children: [
              Icon(
                selected ? item.active : item.icon,
                size: 20,
                color: selected ? AppColors.mint : AppColors.inkDim,
              ),
              const SizedBox(height: 4),
              Text(
                item.label,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected ? AppColors.ink : AppColors.inkDim,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
