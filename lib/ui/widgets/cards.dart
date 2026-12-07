import 'package:flutter/material.dart';

import '../../core/categories.dart';
import '../../core/format.dart';
import '../../core/models.dart';
import '../../core/theme.dart';
import 'avatar.dart';
import 'buttons.dart';
import 'common.dart';
import 'glass.dart';
import 'motion.dart';

/// Gradient tile with the group's emoji — the app's recurring "cover".
class GroupCover extends StatelessWidget {
  const GroupCover({
    super.key,
    required this.emoji,
    required this.cover,
    this.size = 52,
    this.radiusFactor = 0.32,
    this.glow = true,
  });

  final String emoji;
  final int cover;
  final double size;
  final double radiusFactor;
  final bool glow;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.cover(cover);
    final accent = AppColors.coverAccent(cover);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * radiusFactor),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ),
        border: Border.all(color: accent.withValues(alpha: 0.22)),
        boxShadow: glow
            ? [
                BoxShadow(
                  color: accent.withValues(alpha: 0.16),
                  blurRadius: size * 0.42,
                  offset: Offset(0, size * 0.14),
                ),
              ]
            : null,
      ),
      alignment: Alignment.center,
      child: Text(
        emoji,
        style: TextStyle(fontSize: size * 0.44, height: 1),
      ),
    );
  }
}

class BalancePill extends StatelessWidget {
  const BalancePill({
    super.key,
    required this.cents,
    this.currency = 'INR',
    this.compact = false,
  });

  final int cents;
  final String currency;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final (color, label) = switch (cents) {
      > 0 => (AppColors.mint, compact ? 'owed' : 'you’re owed'),
      < 0 => (AppColors.coral, compact ? 'owe' : 'you owe'),
      _ => (AppColors.inkDim, 'settled'),
    };
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 9 : 11,
        vertical: compact ? 5 : 6,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.20)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            cents == 0
                ? 'All square'
                : moneyAbs(cents, currency: currency, compact: true),
            style: TextStyle(
              fontFamily: 'Sora',
              fontSize: compact ? 12 : 13,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.3,
              color: color,
            ),
          ),
          if (!compact)
            Text(
              label,
              style: TextStyle(
                fontSize: 9,
                height: 1.3,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.3,
                color: color.withValues(alpha: 0.75),
              ),
            ),
        ],
      ),
    );
  }
}

class GroupCard extends StatelessWidget {
  const GroupCard({super.key, required this.group, this.onTap, this.index = 0});

  final TripGroup group;
  final VoidCallback? onTap;
  final int index;

  @override
  Widget build(BuildContext context) {
    final accent = AppColors.coverAccent(group.cover);
    return ScaleTap(
      onTap: onTap,
      child: Glass(
        radius: 22,
        blur: 0,
        padding: EdgeInsets.zero,
        borderColor: accent.withValues(alpha: 0.13),
        child: Stack(
          children: [
            Positioned(
              left: -40,
              top: -50,
              child: IgnorePointer(
                child: Container(
                  width: 150,
                  height: 150,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        accent.withValues(alpha: 0.16),
                        accent.withValues(alpha: 0),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 14, 12, 13),
              child: Column(
                children: [
                  Row(
                    children: [
                      GroupCover(
                        emoji: group.emoji,
                        cover: group.cover,
                        size: 50,
                        glow: false,
                      ),
                      const SizedBox(width: 13),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              group.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontFamily: 'Sora',
                                fontSize: 15.5,
                                fontWeight: FontWeight.w600,
                                letterSpacing: -0.3,
                                color: AppColors.ink,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              _subtitle(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: AppColors.inkDim,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      BalancePill(
                        cents: group.myBalanceCents,
                        currency: group.currency,
                        compact: true,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      AvatarStack(
                        users: group.membersPreview,
                        size: 22,
                        max: 4,
                        ringColor: AppColors.bgCard,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          group.lastExpense == null
                              ? (group.expenseCount == 0
                                  ? 'No expenses yet'
                                  : '${group.expenseCount} expenses · ${money(group.totalCents, currency: group.currency, compact: true)}')
                              : '“${group.lastExpense}”',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11,
                            fontStyle: FontStyle.italic,
                            color: AppColors.inkFaint,
                          ),
                        ),
                      ),
                      const Icon(
                        Icons.chevron_right_rounded,
                        size: 17,
                        color: AppColors.inkFaint,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _subtitle() {
    final people = group.memberCount == 1
        ? '1 member'
        : '${group.memberCount} members';
    final total = money(group.totalCents, currency: group.currency, compact: true);
    return '$people · $total';
  }
}

class ExpenseTile extends StatelessWidget {
  const ExpenseTile({
    super.key,
    required this.expense,
    this.onTap,
    this.showDate = false,
  });

  final Expense expense;
  final VoidCallback? onTap;
  final bool showDate;

  @override
  Widget build(BuildContext context) {
    final meta = categoryOf(expense.category);
    final mine = expense.myShareCents;
    return ScaleTap(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 9),
        child: Row(
          children: [
            CategoryBadge(icon: meta.icon, color: meta.color, size: 42),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    expense.description,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${expense.paidBy.name} paid · ${splitLabel(expense.splitType)}'
                    '${showDate ? ' · ${shortDate(expense.spentAt)}' : ''}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.inkDim,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  money(expense.amountCents, currency: expense.currency),
                  style: AppText.number.copyWith(fontSize: 14),
                ),
                if (mine > 0)
                  Text(
                    'you ${money(mine, currency: expense.currency, compact: true)}',
                    style: const TextStyle(
                      fontSize: 10,
                      color: AppColors.inkFaint,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

String splitLabel(String type) => switch (type) {
      'exact' => 'exact split',
      'percent' => 'by percent',
      'shares' => 'by shares',
      _ => 'split equally',
    };

class ActivityTile extends StatelessWidget {
  const ActivityTile({super.key, required this.item, this.onTap});

  final ActivityItem item;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final settlement = item.type == 'settlement';
    final join = item.type == 'join';
    final accent = settlement
        ? AppColors.mint
        : join
            ? AppColors.iris
            : categoryOf(item.category ?? 'other').color;
    final icon = settlement
        ? Icons.handshake_rounded
        : join
            ? Icons.person_add_alt_1_rounded
            : categoryOf(item.category ?? 'other').icon;

    return ScaleTap(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 9),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Avatar(
                  name: item.actor.name,
                  colorIndex: item.actor.avatarColor,
                  size: 40,
                ),
                Positioned(
                  right: -3,
                  bottom: -3,
                  child: Container(
                    width: 19,
                    height: 19,
                    decoration: BoxDecoration(
                      color: const Color(0xFF101725),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: accent.withValues(alpha: 0.5),
                        width: 1,
                      ),
                    ),
                    child: Icon(icon, size: 10, color: accent),
                  ),
                ),
              ],
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      height: 1.35,
                      fontWeight: FontWeight.w600,
                      color: AppColors.inkSoft,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      Text(
                        item.emoji,
                        style: const TextStyle(fontSize: 10),
                      ),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          '${item.groupName} · ${timeAgo(item.createdAt)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 10.5,
                            color: AppColors.inkFaint,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (item.amountCents != null) ...[
              const SizedBox(width: 10),
              Text(
                money(item.amountCents!, currency: item.currency, compact: true),
                style: AppText.number.copyWith(
                  fontSize: 12.5,
                  color: settlement ? AppColors.mint : AppColors.inkSoft,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class MemberBalanceRow extends StatelessWidget {
  const MemberBalanceRow({
    super.key,
    required this.member,
    this.currency = 'INR',
    this.isMe = false,
    this.trailing,
    this.onTap,
  });

  final Member member;
  final String currency;
  final bool isMe;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final balance = member.balanceCents;
    final color = balance > 0
        ? AppColors.mint
        : balance < 0
            ? AppColors.coral
            : AppColors.inkDim;
    return ScaleTap(
      onTap: onTap,
      haptics: onTap != null,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 9),
        child: Row(
          children: [
            Avatar(
              name: member.name,
              colorIndex: member.avatarColor,
              size: 40,
              ring: isMe,
              borderColor: AppColors.mint.withValues(alpha: 0.55),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          isMe ? '${member.name} (you)' : member.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.ink,
                          ),
                        ),
                      ),
                      if (member.placeholder) ...[
                        const SizedBox(width: 6),
                        const PillTag(
                          label: 'INVITED',
                          color: AppColors.amber,
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'paid ${money(member.paidCents, currency: currency, compact: true)}'
                    ' · share ${money(member.shareCents, currency: currency, compact: true)}',
                    style: const TextStyle(
                      fontSize: 10.5,
                      color: AppColors.inkFaint,
                    ),
                  ),
                ],
              ),
            ),
            ?trailing,
            const SizedBox(width: 8),
            Text(
              balance == 0 ? '—' : signedMoney(balance, currency: currency),
              style: TextStyle(
                fontFamily: 'Sora',
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class MetricTile extends StatelessWidget {
  const MetricTile({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    this.footnote,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final String? footnote;

  @override
  Widget build(BuildContext context) {
    return Glass(
      radius: 18,
      blur: 0,
      padding: const EdgeInsets.fromLTRB(13, 13, 13, 13),
      borderColor: color.withValues(alpha: 0.12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 14, color: color),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 8.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.9,
                    color: color.withValues(alpha: 0.9),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              maxLines: 1,
              style: AppText.number.copyWith(fontSize: 19),
            ),
          ),
          if (footnote != null) ...[
            const SizedBox(height: 2),
            Text(
              footnote!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 9.5,
                color: AppColors.inkFaint,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class InfoBanner extends StatelessWidget {
  const InfoBanner({
    super.key,
    required this.text,
    this.icon = Icons.info_outline_rounded,
    this.color = AppColors.iris,
    this.actionLabel,
    this.onAction,
  });

  final String text;
  final IconData icon;
  final Color color;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 11, 12, 11),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.14)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 11.5,
                height: 1.45,
                color: AppColors.inkDim,
              ),
            ),
          ),
          if (actionLabel != null) ...[
            const SizedBox(width: 6),
            TextArrowButton(
              label: actionLabel!,
              color: color,
              onTap: onAction,
            ),
          ],
        ],
      ),
    );
  }
}

class EmptyGroupTile extends StatelessWidget {
  const EmptyGroupTile({super.key, required this.onTap, this.onJoin});

  final VoidCallback onTap;
  final VoidCallback? onJoin;

  @override
  Widget build(BuildContext context) {
    return ScaleTap(
      onTap: onTap,
      child: Glass(
        radius: 22,
        blur: 0,
        borderColor: AppColors.mint.withValues(alpha: 0.16),
        child: Column(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.mint.withValues(alpha: 0.10),
              ),
              child: const Icon(
                Icons.add_rounded,
                color: AppColors.mint,
                size: 22,
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'Start a new trip',
              style: TextStyle(
                fontFamily: 'Sora',
                fontSize: 14.5,
                fontWeight: FontWeight.w600,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 3),
            const Text(
              'Name it, invite the crew, log the first chai.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11,
                height: 1.4,
                color: AppColors.inkDim,
              ),
            ),
            if (onJoin != null) ...[
              const SizedBox(height: 8),
              TextArrowButton(
                label: 'I have an invite code',
                onTap: onJoin,
                color: AppColors.inkDim,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
