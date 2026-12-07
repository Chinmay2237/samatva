import 'package:flutter/material.dart';

import '../../app.dart';
import '../../core/api.dart';
import '../../core/categories.dart';
import '../../core/format.dart';
import '../../core/models.dart';
import '../../core/theme.dart';
import '../nav.dart';
import '../sheets/expense_sheet.dart';
import '../sheets/group_settings_sheet.dart';
import '../widgets/aurora_background.dart';
import '../widgets/avatar.dart';
import '../widgets/buttons.dart';
import '../widgets/cards.dart';
import '../widgets/charts.dart';
import '../widgets/common.dart';
import '../widgets/glass.dart';
import '../widgets/motion.dart';
import 'add_expense_screen.dart';
import 'settle_screen.dart';

Future<void> openGroup(BuildContext context, Object groupOrId) {
  final id = groupOrId is TripGroup ? groupOrId.id : groupOrId.toString();
  return pushScreen(context, GroupScreen(groupId: id));
}

class GroupScreen extends StatefulWidget {
  const GroupScreen({super.key, required this.groupId});

  final String groupId;

  @override
  State<GroupScreen> createState() => _GroupScreenState();
}

class _GroupScreenState extends State<GroupScreen> {
  GroupDetail? _detail;
  String? _error;
  bool _loading = true;
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool quiet = false}) async {
    if (!quiet) setState(() => _loading = true);
    try {
      final detail =
          await AppScope.read(context).fetchGroup(widget.groupId);
      if (!mounted) return;
      setState(() {
        _detail = detail;
        _error = null;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Could not load this circle.';
        _loading = false;
      });
    }
  }

  void _adopt(GroupDetail? detail) {
    if (detail != null && mounted) {
      setState(() => _detail = detail);
    }
  }

  Future<void> _addExpense() async {
    final detail = _detail;
    if (detail == null) return;
    _adopt(await openAddExpense(context, detail));
  }

  Future<void> _settle({Member? from, Member? to, int? amount}) async {
    final detail = _detail;
    if (detail == null) return;
    _adopt(
      await openSettleUp(
        context,
        detail,
        presetFrom: from,
        presetTo: to,
        presetAmount: amount,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final detail = _detail;

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: AuroraBackground(
        child: detail == null
            ? _LoadingState(
                loading: _loading,
                error: _error,
                onRetry: () => _load(),
                onBack: () => Navigator.of(context).maybePop(),
              )
            : RefreshIndicator(
                color: AppColors.mint,
                backgroundColor: AppColors.bgCard,
                onRefresh: () => _load(quiet: true),
                child: CustomScrollView(
                  physics: const AlwaysScrollableScrollPhysics(
                    parent: BouncingScrollPhysics(),
                  ),
                  slivers: [
                    SliverToBoxAdapter(
                      child: _GroupHero(
                        detail: detail,
                        onBack: () => Navigator.of(context).maybePop(),
                        onMore: () => _openSettings(detail),
                        onSettle: () => _settle(),
                        onInvite: () => _openSettings(detail),
                      ),
                    ),
                    SliverPersistentHeader(
                      pinned: true,
                      delegate: _TabsDelegate(
                        tab: _tab,
                        onChanged: (value) => setState(() => _tab = value),
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: ScreenBody(
                        padding: EdgeInsets.fromLTRB(
                          Layout.pagePadding(context).horizontal / 2 + 6,
                          10,
                          Layout.pagePadding(context).horizontal / 2 + 6,
                          130,
                        ),
                        child: SoftSwitcher(
                          child: switch (_tab) {
                            1 => _BalancesTab(
                                key: const ValueKey('balances'),
                                detail: detail,
                                onSettle: _settle,
                              ),
                            2 => _InsightsTab(
                                key: const ValueKey('insights'),
                                detail: detail,
                              ),
                            _ => _ExpensesTab(
                                key: const ValueKey('expenses'),
                                detail: detail,
                                onAdd: _addExpense,
                                onOpenExpense: (expense) => _openExpense(
                                  expense,
                                ),
                              ),
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ),
      ),
      floatingActionButton: detail == null
          ? null
          : Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: GradientCircleButton(
                icon: Icons.add_rounded,
                size: 56,
                iconSize: 27,
                onTap: _addExpense,
              ),
            ),
    );
  }

  Future<void> _openExpense(Expense expense) async {
    final result = await showExpenseSheet(context, expense);
    if (result != null) _adopt(result);
  }

  Future<void> _openSettings(GroupDetail detail) async {
    final result = await showGroupSettings(context, detail);
    if (result == null || !mounted) return;
    if (result.closed) {
      Navigator.of(context).maybePop();
      return;
    }
    _adopt(result.detail);
  }
}

class _LoadingState extends StatelessWidget {
  const _LoadingState({
    required this.loading,
    required this.error,
    required this.onRetry,
    required this.onBack,
  });

  final bool loading;
  final String? error;
  final VoidCallback onRetry;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Row(
              children: [
                GlassIconButton(
                  icon: Icons.arrow_back_rounded,
                  onTap: onBack,
                ),
              ],
            ),
          ),
          Expanded(
            child: loading
                ? const LoadingView(label: 'Opening the ledger…')
                : ErrorView(message: error ?? 'Something went wrong.', onRetry: onRetry),
          ),
        ],
      ),
    );
  }
}

class _GroupHero extends StatelessWidget {
  const _GroupHero({
    required this.detail,
    required this.onBack,
    required this.onMore,
    required this.onSettle,
    required this.onInvite,
  });

  final GroupDetail detail;
  final VoidCallback onBack;
  final VoidCallback onMore;
  final VoidCallback onSettle;
  final VoidCallback onInvite;

  @override
  Widget build(BuildContext context) {
    final group = detail.group;
    final colors = AppColors.cover(group.cover);
    final accent = AppColors.coverAccent(group.cover);
    final balance = detail.myBalanceCents;
    final budget = group.budgetCents;

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [colors.first, colors.last, AppColors.bg],
          stops: const [0, 0.55, 1],
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            top: -80,
            right: -50,
            child: IgnorePointer(
              child: Container(
                width: 240,
                height: 240,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      accent.withValues(alpha: 0.22),
                      accent.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      GlassIconButton(
                        icon: Icons.arrow_back_rounded,
                        onTap: onBack,
                      ),
                      const Spacer(),
                      GlassIconButton(
                        icon: Icons.ios_share_rounded,
                        onTap: onInvite,
                        tooltip: 'Invite friends',
                      ),
                      const SizedBox(width: 8),
                      GlassIconButton(
                        icon: Icons.more_horiz_rounded,
                        onTap: onMore,
                        tooltip: 'Circle settings',
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      GroupCover(
                        emoji: group.emoji,
                        cover: group.cover,
                        size: 66,
                        radiusFactor: 0.3,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              group.name,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontFamily: 'Sora',
                                fontSize: 26,
                                height: 1.15,
                                fontWeight: FontWeight.w600,
                                letterSpacing: -0.9,
                                color: AppColors.ink,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              _meta(group, detail),
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: Colors.white.withValues(alpha: 0.55),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      AvatarStack(
                        users: detail.members,
                        size: 26,
                        max: 5,
                        ringColor: colors.first,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            _HeroChip(
                              icon: Icons.tag_rounded,
                              label: group.inviteCode,
                              accent: accent,
                            ),
                            if (budget != null && budget > 0)
                              _HeroChip(
                                icon: Icons.savings_outlined,
                                label:
                                    '${money(detail.stats.totalCents, currency: group.currency, compact: true)} / ${money(budget, currency: group.currency, compact: true)}',
                                accent: AppColors.amber,
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  _HeroBalance(
                    balance: balance,
                    currency: group.currency,
                    accent: accent,
                    onSettle: onSettle,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _meta(TripGroup group, GroupDetail detail) {
    final people = detail.members.length;
    final expenses = detail.stats.expenseCount;
    return '$people ${people == 1 ? 'member' : 'members'} · $expenses ${expenses == 1 ? 'expense' : 'expenses'} · ${group.currency}';
  }
}

class _HeroChip extends StatelessWidget {
  const _HeroChip({
    required this.icon,
    required this.label,
    required this.accent,
  });

  final IconData icon;
  final String label;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: accent.withValues(alpha: 0.18)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: accent),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.3,
                color: accent,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroBalance extends StatelessWidget {
  const _HeroBalance({
    required this.balance,
    required this.currency,
    required this.accent,
    required this.onSettle,
  });

  final int balance;
  final String currency;
  final Color accent;
  final VoidCallback onSettle;

  @override
  Widget build(BuildContext context) {
    final color = balance > 0
        ? AppColors.mint
        : balance < 0
            ? AppColors.coral
            : AppColors.inkDim;
    return Glass(
      radius: 18,
      blur: 22,
      padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
      borderColor: Colors.white.withValues(alpha: 0.10),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color.withValues(alpha: 0.10),
            ),
            child: Icon(
              balance == 0
                  ? Icons.check_rounded
                  : balance > 0
                      ? Icons.south_west_rounded
                      : Icons.north_east_rounded,
              size: 17,
              color: color,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  balance == 0
                      ? 'You are all square'
                      : balance > 0
                          ? 'You are owed'
                          : 'You owe',
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.3,
                    color: AppColors.inkDim,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  balance == 0
                      ? 'Nothing pending'
                      : moneyAbs(balance, currency: currency),
                  style: AppText.number.copyWith(
                    fontSize: 18,
                    color: balance == 0 ? AppColors.ink : color,
                  ),
                ),
              ],
            ),
          ),
          if (balance != 0)
            ScaleTap(
              onTap: onSettle,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
                decoration: BoxDecoration(
                  gradient: AppColors.brandGradient,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Settle',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF04241D),
                      ),
                    ),
                    SizedBox(width: 3),
                    Icon(
                      Icons.arrow_forward_rounded,
                      size: 13,
                      color: Color(0xFF04241D),
                    ),
                  ],
                ),
              ),
            )
          else
            TextButton(
              onPressed: onSettle,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.inkDim,
                padding: const EdgeInsets.symmetric(horizontal: 10),
              ),
              child: const Text(
                'Record',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
              ),
            ),
        ],
      ),
    );
  }
}

class _TabsDelegate extends SliverPersistentHeaderDelegate {
  _TabsDelegate({required this.tab, required this.onChanged});

  final int tab;
  final ValueChanged<int> onChanged;

  static const _height = 58.0;

  @override
  double get minExtent => _height;

  @override
  double get maxExtent => _height;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return Container(
      height: _height,
      color: AppColors.bg.withValues(alpha: 0.94),
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
      child: SegmentedGlass<int>(
        options: const [
          SegmentOption(value: 0, label: 'Expenses'),
          SegmentOption(value: 1, label: 'Balances'),
          SegmentOption(value: 2, label: 'Insights'),
        ],
        selected: tab,
        onChanged: onChanged,
        compact: true,
        height: 42,
      ),
    );
  }

  @override
  bool shouldRebuild(covariant _TabsDelegate old) => old.tab != tab;
}

class _ExpensesTab extends StatelessWidget {
  const _ExpensesTab({
    super.key,
    required this.detail,
    required this.onAdd,
    required this.onOpenExpense,
  });

  final GroupDetail detail;
  final VoidCallback onAdd;
  final ValueChanged<Expense> onOpenExpense;

  @override
  Widget build(BuildContext context) {
    final expenses = detail.expenses;
    final currency = detail.group.currency;

    if (expenses.isEmpty) {
      return EmptyState(
        icon: Icons.receipt_long_rounded,
        title: 'The first receipt',
        message:
            'Log the cab from the airport, the villa deposit, the round of drinks. Everything after that is arithmetic.',
        actionLabel: 'Log an expense',
        onAction: onAdd,
      );
    }

    final byDay = <String, List<Expense>>{};
    for (final expense in expenses) {
      byDay.putIfAbsent(dayLabel(expense.spentAt), () => []).add(expense);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                '${expenses.length} ${expenses.length == 1 ? 'expense' : 'expenses'}',
                style: AppText.label.copyWith(fontSize: 9.5),
              ),
            ),
            Text(
              money(detail.stats.totalCents, currency: currency),
              style: AppText.number.copyWith(
                fontSize: 12.5,
                color: AppColors.inkDim,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        for (final entry in byDay.entries) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(2, 18, 2, 6),
            child: Row(
              children: [
                Text(
                  entry.key.toUpperCase(),
                  style: AppText.label.copyWith(fontSize: 9.5),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Container(
                    height: 1,
                    color: Colors.white.withValues(alpha: 0.06),
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  money(
                    entry.value.fold<int>(
                      0,
                      (sum, e) => sum + e.amountCents,
                    ),
                    currency: currency,
                    compact: true,
                  ),
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: AppColors.inkFaint,
                  ),
                ),
              ],
            ),
          ),
          Glass(
            radius: 20,
            blur: 0,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            child: Column(
              children: [
                for (var i = 0; i < entry.value.length; i++)
                  Column(
                    children: [
                      if (i > 0) const GlassDivider(opacity: 0.05),
                      ExpenseTile(
                        expense: entry.value[i],
                        onTap: () => onOpenExpense(entry.value[i]),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 20),
        Center(
          child: Text(
            'Built with integer paisa — no rounding ghosts.',
            style: TextStyle(
              fontSize: 10,
              color: AppColors.inkFaint.withValues(alpha: 0.8),
            ),
          ),
        ),
      ],
    );
  }
}

class _BalancesTab extends StatelessWidget {
  const _BalancesTab({
    super.key,
    required this.detail,
    required this.onSettle,
  });

  final GroupDetail detail;
  final Future<void> Function({Member? from, Member? to, int? amount}) onSettle;

  @override
  Widget build(BuildContext context) {
    final currency = detail.group.currency;
    final me = AppScope.read(context).user;
    final plan = detail.settlePlan;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionTitle(
          title: 'Who stands where',
          subtitle: 'Paid versus consumed',
          padding: EdgeInsets.fromLTRB(0, 8, 0, 8),
        ),
        Glass(
          radius: 22,
          blur: 0,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          child: Column(
            children: [
              for (var i = 0; i < detail.members.length; i++)
                Column(
                  children: [
                    if (i > 0) const GlassDivider(opacity: 0.05),
                    MemberBalanceRow(
                      member: detail.members[i],
                      currency: currency,
                      isMe: detail.members[i].id == me?.id,
                    ),
                  ],
                ),
            ],
          ),
        ),
        SectionTitle(
          title: 'Fewest transfers',
          subtitle: plan.isEmpty
              ? 'Nobody needs to move money'
              : '${plan.length} ${plan.length == 1 ? 'payment' : 'payments'} to settle everything',
          padding: const EdgeInsets.fromLTRB(0, 26, 0, 8),
        ),
        if (plan.isEmpty)
          const InfoBanner(
            icon: Icons.verified_rounded,
            color: AppColors.mint,
            text:
                'All square. The algorithm found nothing left to transfer — settle up once and the circle is even.',
          )
        else
          Glass(
            radius: 22,
            blur: 0,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            borderColor: AppColors.mint.withValues(alpha: 0.10),
            child: Column(
              children: [
                for (var i = 0; i < plan.length; i++)
                  Column(
                    children: [
                      if (i > 0) const GlassDivider(opacity: 0.05),
                      _SettleRow(
                        item: plan[i],
                        currency: currency,
                        onTap: () => onSettle(
                          from: plan[i].from,
                          to: plan[i].to,
                          amount: plan[i].amountCents,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        const SizedBox(height: 20),
        PrimaryButton(
          label: 'Settle up',
          icon: Icons.handshake_rounded,
          onPressed: () => onSettle(),
        ),
        const SizedBox(height: 10),
        const Text(
          'Settlements count toward balances but never change what was spent.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 10,
            height: 1.5,
            color: AppColors.inkFaint,
          ),
        ),
      ],
    );
  }
}

class _SettleRow extends StatelessWidget {
  const _SettleRow({
    required this.item,
    required this.currency,
    required this.onTap,
  });

  final SettleItem item;
  final String currency;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Avatar(
            name: item.from.name,
            colorIndex: item.from.avatarColor,
            size: 32,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${firstName(item.from.name)} → ${firstName(item.to.name)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  money(item.amountCents, currency: currency),
                  style: const TextStyle(
                    fontSize: 10.5,
                    color: AppColors.inkDim,
                  ),
                ),
              ],
            ),
          ),
          Avatar(
            name: item.to.name,
            colorIndex: item.to.avatarColor,
            size: 32,
          ),
          const SizedBox(width: 8),
          ScaleTap(
            onTap: onTap,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: AppColors.mint.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(9),
                border: Border.all(
                  color: AppColors.mint.withValues(alpha: 0.18),
                ),
              ),
              child: const Text(
                'Record',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.mint,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InsightsTab extends StatelessWidget {
  const _InsightsTab({super.key, required this.detail});

  final GroupDetail detail;

  @override
  Widget build(BuildContext context) {
    final stats = detail.stats;
    final group = detail.group;
    final currency = group.currency;
    final budget = group.budgetCents;

    if (stats.expenseCount == 0) {
      return const EmptyState(
        icon: Icons.insights_rounded,
        title: 'Insights after the first expense',
        message:
            'Category breakdowns, who paid what, and your budget pace appear here once the ledger has something in it.',
      );
    }

    final topCategory = stats.perCategory.isEmpty
        ? null
        : categoryOf(stats.perCategory.first.category);
    final ratio = budget != null && budget > 0
        ? (stats.totalCents / budget).clamp(0.0, 2.0)
        : 0.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: MetricTile(
                label: 'Total spent',
                value: money(stats.totalCents, currency: currency, compact: true),
                icon: Icons.account_balance_wallet_outlined,
                color: AppColors.iris,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: MetricTile(
                label: 'Your share',
                value: money(stats.myShareCents, currency: currency, compact: true),
                icon: Icons.person_outline_rounded,
                color: AppColors.mint,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: MetricTile(
                label: 'Per head',
                value: money(
                  detail.members.isEmpty
                      ? 0
                      : stats.totalCents ~/ detail.members.length,
                  currency: currency,
                  compact: true,
                ),
                icon: Icons.groups_2_outlined,
                color: AppColors.amber,
              ),
            ),
          ],
        ),
        if (budget != null && budget > 0) ...[
          const SizedBox(height: 14),
          Glass(
            radius: 22,
            blur: 0,
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
            borderColor: AppColors.amber.withValues(alpha: 0.13),
            child: Row(
              children: [
                ProgressRing(
                  value: ratio.clamp(0.0, 1.0),
                  size: 84,
                  stroke: 8,
                  colors: ratio >= 1
                      ? const [AppColors.coral, AppColors.coralDeep]
                      : const [AppColors.amber, AppColors.mint],
                  child: Text(
                    '${(ratio * 100).round()}%',
                    style: AppText.number.copyWith(
                      fontSize: 17,
                      color: ratio >= 1 ? AppColors.coral : AppColors.ink,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'BUDGET PACE',
                        style: AppText.label,
                      ),
                      const SizedBox(height: 5),
                      Text(
                        money(budget, currency: currency),
                        style: AppText.number.copyWith(fontSize: 21),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        ratio >= 1
                            ? 'Over budget by ${moneyAbs(stats.totalCents - budget, currency: currency)}'
                            : '${money(budget - stats.totalCents, currency: currency)} left in the pot',
                        style: TextStyle(
                          fontSize: 11,
                          color: ratio >= 1
                              ? AppColors.coral
                              : AppColors.inkDim,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
        const SectionTitle(
          title: 'Where it went',
          subtitle: 'By category',
          padding: EdgeInsets.fromLTRB(0, 24, 0, 6),
        ),
        Glass(
          radius: 22,
          blur: 0,
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
          child: Column(
            children: [
              Center(
                child: DonutChart(
                  items: stats.perCategory,
                  totalCents: stats.totalCents,
                  currency: currency,
                  size: 156,
                  stroke: 16,
                  centerTitle: topCategory?.label.toUpperCase() ?? 'TOTAL',
                  centerValue: topCategory == null
                      ? money(stats.totalCents, currency: currency, compact: true)
                      : money(stats.perCategory.first.amountCents,
                          currency: currency, compact: true),
                ),
              ),
              const SizedBox(height: 14),
              const GlassDivider(opacity: 0.05),
              const SizedBox(height: 6),
              for (final item in stats.perCategory)
                CategoryBarRow(
                  category: item.category,
                  amountCents: item.amountCents,
                  fraction: stats.totalCents == 0
                      ? 0
                      : item.amountCents / stats.totalCents,
                  currency: currency,
                ),
            ],
          ),
        ),
        const SectionTitle(
          title: 'Who paid what',
          subtitle: 'Cash out versus fair share',
          padding: EdgeInsets.fromLTRB(0, 24, 0, 6),
        ),
        Glass(
          radius: 22,
          blur: 0,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          child: Column(
            children: [
              for (var i = 0; i < stats.byMember.length; i++)
                Column(
                  children: [
                    if (i > 0) const GlassDivider(opacity: 0.05),
                    _MemberSpendRow(
                      spend: stats.byMember[i],
                      currency: currency,
                    ),
                  ],
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MemberSpendRow extends StatelessWidget {
  const _MemberSpendRow({required this.spend, required this.currency});

  final MemberSpend spend;
  final String currency;

  @override
  Widget build(BuildContext context) {
    final delta = spend.paidCents - spend.shareCents;
    final color = delta > 0
        ? AppColors.mint
        : delta < 0
            ? AppColors.coral
            : AppColors.inkDim;
    final maxValue = spend.paidCents > spend.shareCents
        ? spend.paidCents
        : spend.shareCents;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Avatar(name: spend.name, colorIndex: spend.avatarColor, size: 34),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        spend.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      delta == 0 ? '—' : signedMoney(delta, currency: currency),
                      style: TextStyle(
                        fontFamily: 'Sora',
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: color,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                Row(
                  children: [
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(3),
                        child: Stack(
                          children: [
                            Container(
                              height: 4,
                              color: Colors.white.withValues(alpha: 0.05),
                            ),
                            FractionallySizedBox(
                              widthFactor: maxValue == 0
                                  ? 0
                                  : (spend.paidCents / maxValue)
                                      .clamp(0.0, 1.0),
                              child: Container(
                                height: 4,
                                color: AppColors.mint.withValues(alpha: 0.7),
                              ),
                            ),
                            FractionallySizedBox(
                              widthFactor: maxValue == 0
                                  ? 0
                                  : (spend.shareCents / maxValue)
                                      .clamp(0.0, 1.0),
                              child: Container(
                                height: 4,
                                color: AppColors.iris.withValues(alpha: 0.65),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        'paid ${money(spend.paidCents, currency: currency, compact: true)} · share ${money(spend.shareCents, currency: currency, compact: true)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.right,
                        style: const TextStyle(
                          fontSize: 9,
                          color: AppColors.inkFaint,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
