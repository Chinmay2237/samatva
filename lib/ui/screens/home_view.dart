import 'package:flutter/material.dart';

import '../../app.dart';
import '../../core/categories.dart';
import '../../core/format.dart';
import '../../core/models.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../nav.dart';
import '../sheets/server_sheet.dart';
import '../widgets/avatar.dart';
import '../widgets/buttons.dart';
import '../widgets/cards.dart';
import '../widgets/charts.dart';
import '../widgets/common.dart';
import '../widgets/glass.dart';
import '../widgets/motion.dart';
import 'group_screen.dart';
import 'join_group_screen.dart';
import 'new_group_screen.dart';
import 'search_screen.dart';

class HomeView extends StatelessWidget {
  const HomeView({
    super.key,
    required this.onOpenGroups,
    required this.onOpenProfile,
    required this.onOpenActivity,
  });

  final VoidCallback onOpenGroups;
  final VoidCallback onOpenProfile;
  final VoidCallback onOpenActivity;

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
    final pad = Layout.pagePadding(context);

    return RefreshIndicator(
      color: AppColors.mint,
      backgroundColor: AppColors.bgCard,
      onRefresh: () => _refresh(context),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        padding: EdgeInsets.fromLTRB(pad.left, 6, pad.right, 118),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: Layout.maxContent),
              child: home == null
                  ? _HomePlaceholder(store: store)
                  : _HomeContent(
                      home: home,
                      onOpenGroups: onOpenGroups,
                      onOpenProfile: onOpenProfile,
                      onOpenActivity: onOpenActivity,
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HomePlaceholder extends StatelessWidget {
  const _HomePlaceholder({required this.store});

  final AppStore store;

  @override
  Widget build(BuildContext context) {
    if (store.loadingHome) {
      return const Padding(
        padding: EdgeInsets.only(top: 120),
        child: LoadingView(),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(top: 90),
      child: Column(
        children: [
          const ErrorView(
            message:
                'We could not load your ledger. Check the server is running, then try again.',
          ),
          const SizedBox(height: 6),
          SizedBox(
            width: 190,
            child: SecondaryButton(
              label: 'Reload',
              icon: Icons.refresh_rounded,
              onPressed: () => store.loadHome().catchError((_) {
                if (context.mounted) {
                  showSnack(context, 'Still offline.', error: true);
                }
              }),
            ),
          ),
          const SizedBox(height: 10),
          TextButton.icon(
            onPressed: () => showServerSheet(context),
            icon: const Icon(Icons.tune_rounded, size: 16),
            label: const Text('Server settings'),
          ),
        ],
      ),
    );
  }
}

class _HomeContent extends StatelessWidget {
  const _HomeContent({
    required this.home,
    required this.onOpenGroups,
    required this.onOpenProfile,
    required this.onOpenActivity,
  });

  final HomeData home;
  final VoidCallback onOpenGroups;
  final VoidCallback onOpenProfile;
  final VoidCallback onOpenActivity;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final groups = home.groups;
    final topCategory = home.byCategory.isEmpty ? null : home.byCategory.first;
    final topMeta =
        topCategory == null ? null : categoryOf(topCategory.category);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Reveal(
          child: _Header(
            name: home.user.name,
            avatarColor: home.user.avatarColor,
            now: now,
            onOpenProfile: onOpenProfile,
          ),
        ),
        const SizedBox(height: 20),
        Reveal(
          delay: const Duration(milliseconds: 70),
          child: _BalanceHero(home: home, onTap: onOpenGroups),
        ),
        const SizedBox(height: 12),
        Reveal(
          delay: const Duration(milliseconds: 100),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final compact = constraints.maxWidth < 360;
              final actions = [
                _QuickAction(
                  icon: Icons.add_circle_outline_rounded,
                  label: 'New circle',
                  color: AppColors.mint,
                  onTap: () => startNewGroup(context),
                ),
                _QuickAction(
                  icon: Icons.link_rounded,
                  label: 'Join code',
                  color: AppColors.iris,
                  onTap: () => openJoinGroup(context),
                ),
                _QuickAction(
                  icon: Icons.search_rounded,
                  label: 'Search',
                  color: AppColors.amber,
                  onTap: () => pushScreen(context, const SearchScreen()),
                ),
              ];
              if (compact) {
                return Column(
                  children: [
                    for (var i = 0; i < actions.length; i++) ...[
                      if (i > 0) const SizedBox(height: 8),
                      actions[i],
                    ],
                  ],
                );
              }
              return Row(
                children: [
                  for (var i = 0; i < actions.length; i++) ...[
                    if (i > 0) const SizedBox(width: 8),
                    Expanded(child: actions[i]),
                  ],
                ],
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        Reveal(
          delay: const Duration(milliseconds: 130),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final narrow = constraints.maxWidth < 350;
              final tiles = [
                MetricTile(
                  label: '30-day spend',
                  value: money(home.spent30Cents, compact: true),
                  icon: Icons.local_fire_department_rounded,
                  color: AppColors.amber,
                  footnote: 'your share',
                ),
                MetricTile(
                  label: 'Circles',
                  value: '${home.groupCount}',
                  icon: Icons.blur_circular_rounded,
                  color: AppColors.iris,
                  footnote: home.groupCount == 1 ? 'trip' : 'trips',
                ),
                MetricTile(
                  label: 'Logged',
                  value: '${home.expensesAdded}',
                  icon: Icons.receipt_long_rounded,
                  color: AppColors.mint,
                  footnote: 'by you',
                ),
              ];
              if (narrow) {
                return Column(
                  children: [
                    for (var i = 0; i < tiles.length; i++) ...[
                      if (i > 0) const SizedBox(height: 8),
                      tiles[i],
                    ],
                  ],
                );
              }
              return Row(
                children: [
                  for (var i = 0; i < tiles.length; i++) ...[
                    if (i > 0) const SizedBox(width: 8),
                    Expanded(child: tiles[i]),
                  ],
                ],
              );
            },
          ),
        ),
        Reveal(
          delay: const Duration(milliseconds: 170),
          child: SectionTitle(
            title: 'Your circles',
            subtitle: groups.isEmpty
                ? 'No trips yet'
                : '${groups.length} shared ${groups.length == 1 ? 'ledger' : 'ledgers'}',
            actionLabel: groups.isEmpty ? null : 'See all',
            onAction: onOpenGroups,
          ),
        ),
        if (groups.isEmpty)
          Reveal(
            delay: const Duration(milliseconds: 210),
            child: EmptyGroupTile(
              onTap: () => startNewGroup(context),
              onJoin: () => openJoinGroup(context),
            ),
          )
        else
          Reveal(
            delay: const Duration(milliseconds: 210),
            child: Column(
              children: [
                for (var i = 0; i < groups.length && i < 3; i++) ...[
                  if (i > 0) const SizedBox(height: 9),
                  GroupCard(
                    group: groups[i],
                    index: i,
                    onTap: () => openGroup(context, groups[i]),
                  ),
                ],
              ],
            ),
          ),
        if (home.daily.any((d) => d.amountCents > 0)) ...[
          const SectionTitle(
            title: 'Spending pulse',
            subtitle: 'Your share, last 14 days',
          ),
          Reveal(
            delay: const Duration(milliseconds: 250),
            child: Glass(
              radius: 22,
              blur: 0,
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
              borderColor: AppColors.iris.withValues(alpha: 0.12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              '30-DAY TOTAL',
                              style: AppText.label,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              money(home.spent30Cents),
                              style: AppText.number.copyWith(fontSize: 25),
                            ),
                          ],
                        ),
                      ),
                      if (topMeta != null)
                        PillTag(
                          label: topMeta.label.toUpperCase(),
                          color: topMeta.color,
                          icon: topMeta.icon,
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  DailyBars(days: home.daily, height: 72),
                ],
              ),
            ),
          ),
        ],
        SectionTitle(
          title: 'Recent activity',
          actionLabel: 'All activity',
          onAction: onOpenActivity,
        ),
        Reveal(
          delay: const Duration(milliseconds: 290),
          child: Glass(
            radius: 22,
            blur: 0,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            child: home.activity.isEmpty
                ? const Padding(
                    padding: EdgeInsets.symmetric(vertical: 22),
                    child: Text(
                      'Nothing has happened yet. Log the first expense and the story starts here.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 11.5,
                        height: 1.5,
                        color: AppColors.inkDim,
                      ),
                    ),
                  )
                : Column(
                    children: [
                      for (var i = 0; i < home.activity.length && i < 5; i++)
                        Column(
                          children: [
                            if (i > 0) const GlassDivider(opacity: 0.05),
                            ActivityTile(
                              item: home.activity[i],
                              onTap: () =>
                                  openGroup(context, home.activity[i].groupId),
                            ),
                          ],
                        ),
                    ],
                  ),
          ),
        ),
        const SizedBox(height: 24),
        Reveal(
          delay: const Duration(milliseconds: 330),
          child: _FooterNote(groups: groups.length),
        ),
      ],
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.name,
    required this.avatarColor,
    required this.now,
    required this.onOpenProfile,
  });

  final String name;
  final int avatarColor;
  final DateTime now;
  final VoidCallback onOpenProfile;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                greetingFor(now).toUpperCase(),
                style: AppText.label.copyWith(letterSpacing: 1.8, fontSize: 9.5),
              ),
              const SizedBox(height: 3),
              Text(
                firstName(name),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontFamily: 'Sora',
                  fontSize: 27,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -1,
                  color: AppColors.ink,
                ),
              ),
            ],
          ),
        ),
        GlassIconButton(
          icon: Icons.search_rounded,
          onTap: () => pushScreen(context, const SearchScreen()),
          tooltip: 'Search expenses',
        ),
        const SizedBox(width: 8),
        ScaleTap(
          onTap: onOpenProfile,
          scale: 0.94,
          child: Avatar(
            name: name,
            colorIndex: avatarColor,
            size: 44,
            ring: true,
          ),
        ),
      ],
    );
  }
}

class _BalanceHero extends StatelessWidget {
  const _BalanceHero({required this.home, required this.onTap});

  final HomeData home;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final net = home.netCents;
    final accent = net > 0
        ? AppColors.mint
        : net < 0
            ? AppColors.coral
            : AppColors.iris;
    final headline = net == 0
        ? 'All square'
        : moneyAbs(net, compact: net.abs() >= 100000);

    return ScaleTap(
      onTap: onTap,
      haptics: false,
      child: GlassSheen(
        accent: accent,
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: double.infinity,
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 6,
                children: [
                  Text(
                    'YOUR BALANCE',
                    style: AppText.label.copyWith(color: AppColors.inkDim),
                  ),
                  PillTag(
                    label: net == 0
                        ? 'SETTLED'
                        : net > 0
                            ? 'IN YOUR FAVOUR'
                            : 'TO PAY',
                    color: accent,
                    icon: net == 0
                        ? Icons.check_rounded
                        : net > 0
                            ? Icons.south_west_rounded
                            : Icons.north_east_rounded,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 9),
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      headline,
                      maxLines: 1,
                      style: AppText.number.copyWith(
                        fontSize: 38,
                        color: net == 0 ? AppColors.ink : accent,
                      ),
                    ),
                  ),
                ),
                if (net != 0) ...[
                  const SizedBox(width: 7),
                  Text(
                    net > 0 ? 'to receive' : 'to settle',
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.inkFaint,
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 14),
            const GlassDivider(opacity: 0.07),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _MiniBalance(
                    label: 'You owe',
                    value: money(home.youOweCents),
                    color: AppColors.coral,
                  ),
                ),
                Container(
                  width: 1,
                  height: 28,
                  color: AppColors.glassBorder,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _MiniBalance(
                    label: 'You’re owed',
                    value: money(home.youAreOwedCents),
                    color: AppColors.mint,
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: AppColors.inkFaint,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniBalance extends StatelessWidget {
  const _MiniBalance({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w600,
            color: AppColors.inkFaint,
          ),
        ),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            maxLines: 1,
            style: TextStyle(
              fontFamily: 'Sora',
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ),
      ],
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ScaleTap(
      onTap: onTap,
      child: Glass(
        radius: 10,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        borderColor: AppColors.glassBorder,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 17, color: color),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FooterNote extends StatelessWidget {
  const _FooterNote({required this.groups});

  final int groups;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(
          Icons.lock_outline_rounded,
          size: 11,
          color: AppColors.inkFaint,
        ),
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            groups == 0
                ? 'Your ledger lives on your own Samatva server.'
                : 'Settle up, stay friends. Every balance sums to zero.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 10,
              height: 1.5,
              color: AppColors.inkFaint,
            ),
          ),
        ),
      ],
    );
  }
}
