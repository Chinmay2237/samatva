import 'package:flutter/material.dart';

import '../../app.dart';
import '../../core/format.dart';
import '../../core/models.dart';
import '../../core/theme.dart';
import '../widgets/avatar.dart';
import '../widgets/buttons.dart';
import '../widgets/cards.dart';
import '../widgets/common.dart';
import '../widgets/glass.dart';
import '../widgets/motion.dart';
import 'group_screen.dart';
import 'join_group_screen.dart';
import 'new_group_screen.dart';

class GroupsView extends StatefulWidget {
  const GroupsView({super.key});

  @override
  State<GroupsView> createState() => _GroupsViewState();
}

class _GroupsViewState extends State<GroupsView> {
  String _filter = 'all';

  Future<void> _refresh(BuildContext context) async {
    try {
      await AppScope.read(context).loadHome();
    } catch (_) {
      if (context.mounted) {
        showSnack(context, 'Could not refresh just now.', error: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final home = store.home;
    final groups = home?.groups ?? const <TripGroup>[];
    final pad = Layout.pagePadding(context);

    final filtered = switch (_filter) {
      'owed' => groups.where((g) => g.myBalanceCents > 0).toList(),
      'owe' => groups.where((g) => g.myBalanceCents < 0).toList(),
      'settled' => groups.where((g) => g.myBalanceCents == 0).toList(),
      _ => groups,
    };

    return RefreshIndicator(
      color: AppColors.mint,
      backgroundColor: AppColors.bgCard,
      onRefresh: () => _refresh(context),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        padding: EdgeInsets.fromLTRB(pad.left, 8, pad.right, 118),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: Layout.maxContent),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Reveal(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'CIRCLES',
                                style: TextStyle(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 1.8,
                                  color: AppColors.inkDim,
                                ),
                              ),
                              SizedBox(height: 3),
                              Text(
                                'Shared ledgers',
                                style: TextStyle(
                                  fontFamily: 'Sora',
                                  fontSize: 25,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: -1,
                                  color: AppColors.ink,
                                ),
                              ),
                            ],
                          ),
                        ),
                        GlassIconButton(
                          icon: Icons.link_rounded,
                          onTap: () => openJoinGroup(context),
                          tooltip: 'Join with code',
                        ),
                        const SizedBox(width: 8),
                        GlassIconButton(
                          icon: Icons.add_rounded,
                          onTap: () => startNewGroup(context),
                          tooltip: 'New circle',
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  if (home != null) _TotalsStrip(home: home),
                  if (groups.length > 1) ...[
                    const SizedBox(height: 14),
                    Reveal(
                      delay: const Duration(milliseconds: 60),
                      child: SegmentedGlass<String>(
                        options: const [
                          SegmentOption(value: 'all', label: 'All'),
                          SegmentOption(value: 'owe', label: 'You owe'),
                          SegmentOption(value: 'owed', label: 'Owed'),
                          SegmentOption(value: 'settled', label: 'Settled'),
                        ],
                        selected: _filter,
                        onChanged: (value) => setState(() => _filter = value),
                        compact: true,
                        height: 40,
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  if (store.loadingHome && home == null)
                    const Padding(
                      padding: EdgeInsets.only(top: 60),
                      child: LoadingView(),
                    )
                  else if (filtered.isEmpty)
                    Reveal(
                      delay: const Duration(milliseconds: 90),
                      child: groups.isEmpty
                          ? EmptyState(
                              icon: Icons.travel_explore_rounded,
                              title: 'No circles yet',
                              message:
                                  'A circle is a trip, a flat, a brunch club — anyone you share money with.',
                              actionLabel: 'Create your first circle',
                              onAction: () => startNewGroup(context),
                              secondaryLabel: 'Join with an invite code',
                              onSecondary: () => openJoinGroup(context),
                            )
                          : EmptyState(
                              icon: Icons.filter_alt_off_rounded,
                              title: 'Nothing in this filter',
                              message:
                                  'Try “All” to see every circle you are part of.',
                              actionLabel: 'Show all circles',
                              onAction: () => setState(() => _filter = 'all'),
                            ),
                    )
                  else
                    Column(
                      children: [
                        for (var i = 0; i < filtered.length; i++) ...[
                          if (i > 0) const SizedBox(height: 9),
                          Reveal(
                            delay: Duration(milliseconds: 60 + i * 45),
                            child: GroupCard(
                              group: filtered[i],
                              index: i,
                              onTap: () => openGroup(context, filtered[i]),
                            ),
                          ),
                        ],
                      ],
                    ),
                  const SizedBox(height: 18),
                  Reveal(
                    delay: const Duration(milliseconds: 140),
                    child: _InviteStrip(onJoin: () => openJoinGroup(context)),
                  ),
                  const SizedBox(height: 18),
                  if (groups.isNotEmpty)
                    ScaleTap(
                      onTap: () => startNewGroup(context),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 15,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.09),
                          ),
                          color: Colors.white.withValues(alpha: 0.02),
                        ),
                        child: const Row(
                          children: [
                            Icon(
                              Icons.add_circle_outline_rounded,
                              size: 18,
                              color: AppColors.mint,
                            ),
                            SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Start another circle',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.inkSoft,
                                ),
                              ),
                            ),
                            Icon(
                              Icons.arrow_forward_rounded,
                              size: 16,
                              color: AppColors.inkFaint,
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TotalsStrip extends StatelessWidget {
  const _TotalsStrip({required this.home});

  final HomeData home;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _TotalCell(
            label: 'You owe',
            value: home.youOweCents,
            color: AppColors.coral,
            icon: Icons.north_east_rounded,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _TotalCell(
            label: 'You’re owed',
            value: home.youAreOwedCents,
            color: AppColors.mint,
            icon: Icons.south_west_rounded,
          ),
        ),
      ],
    );
  }
}

class _TotalCell extends StatelessWidget {
  const _TotalCell({
    required this.label,
    required this.value,
    required this.color,
    required this.icon,
  });

  final String label;
  final int value;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 11, 12, 11),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.13)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 15, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label.toUpperCase(),
                  style: TextStyle(
                    fontSize: 8.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                    color: color.withValues(alpha: 0.85),
                  ),
                ),
                const SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    money(value, compact: true),
                    style: AppText.number.copyWith(
                      fontSize: 15,
                      color: AppColors.ink,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InviteStrip extends StatelessWidget {
  const _InviteStrip({required this.onJoin});

  final VoidCallback onJoin;

  @override
  Widget build(BuildContext context) {
    return Glass(
      radius: 18,
      blur: 0,
      tint: AppColors.iris,
      padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
      borderColor: AppColors.iris.withValues(alpha: 0.15),
      child: Row(
        children: [
          const Avatar(
            name: 'Invite Friends',
            colorIndex: 1,
            size: 34,
          ),
          const SizedBox(width: 11),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Got a code from a friend?',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'Six characters is all it takes.',
                  style: TextStyle(
                    fontSize: 10.5,
                    color: AppColors.inkDim,
                  ),
                ),
              ],
            ),
          ),
          ScaleTap(
            onTap: onJoin,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.iris.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Text(
                'Join',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.iris,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
