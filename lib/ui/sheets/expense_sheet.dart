import 'package:flutter/material.dart';

import '../../app.dart';
import '../../core/categories.dart';
import '../../core/format.dart';
import '../../core/models.dart';
import '../../core/theme.dart';
import '../widgets/avatar.dart';
import '../widgets/buttons.dart';
import '../widgets/cards.dart';
import '../widgets/common.dart';
import '../widgets/glass.dart';

Future<GroupDetail?> showExpenseSheet(
  BuildContext context,
  Expense expense,
) {
  final meta = categoryOf(expense.category);
  return showGlassSheet<GroupDetail?>(
    context: context,
    title: expense.description,
    subtitle:
        '${meta.label} · ${dayLabel(expense.spentAt)} · ${splitLabel(expense.splitType)}',
    child: _ExpenseBody(expense: expense),
  );
}

class _ExpenseBody extends StatelessWidget {
  const _ExpenseBody({required this.expense});

  final Expense expense;

  Future<void> _delete(BuildContext context) async {
    final ok = await showGlassConfirm(
      context: context,
      title: 'Delete this expense?',
      message:
          '“${expense.description}” and its splits will be removed. Balances recalculate immediately.',
      confirmText: 'Delete',
      destructive: true,
      icon: Icons.delete_outline_rounded,
    );
    if (!ok || !context.mounted) return;
    try {
      final updated = await AppScope.read(context).deleteExpense(expense.id);
      if (context.mounted) Navigator.of(context).pop(updated);
    } catch (_) {
      if (context.mounted) {
        showSnack(context, 'Could not delete that expense.', error: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final meta = categoryOf(expense.category);
    final currency = expense.currency;
    final totalWeight = expense.splits.fold<double>(
      0,
      (sum, split) => sum + (split.weight ?? 0),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          decoration: BoxDecoration(
            color: meta.color.withValues(alpha: 0.07),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: meta.color.withValues(alpha: 0.15)),
          ),
          child: Row(
            children: [
              CategoryBadge(icon: meta.icon, color: meta.color, size: 44),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'TOTAL',
                      style: AppText.label.copyWith(
                        fontSize: 9,
                        color: meta.color.withValues(alpha: 0.85),
                      ),
                    ),
                    const SizedBox(height: 3),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        money(expense.amountCents, currency: currency),
                        style: AppText.number.copyWith(fontSize: 28),
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Avatar(
                    name: expense.paidBy.name,
                    colorIndex: expense.paidBy.avatarColor,
                    size: 30,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${firstName(expense.paidBy.name)} paid',
                    style: const TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.inkDim,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            const Expanded(
              child: Text('SPLIT BETWEEN', style: AppText.label),
            ),
            PillTag(
              label: splitLabel(expense.splitType).toUpperCase(),
              color: AppColors.iris,
            ),
          ],
        ),
        const SizedBox(height: 8),
        for (final split in expense.splits)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 7),
            child: Row(
              children: [
                Avatar(
                  name: split.name,
                  colorIndex: split.avatarColor,
                  size: 34,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        split.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink,
                        ),
                      ),
                      if (split.weight != null && totalWeight > 0)
                        Text(
                          expense.splitType == 'percent'
                              ? '${split.weight!.toStringAsFixed(split.weight! % 1 == 0 ? 0 : 1)}% of the bill'
                              : '${split.weight!.toStringAsFixed(split.weight! % 1 == 0 ? 0 : 1)} shares',
                          style: const TextStyle(
                            fontSize: 9.5,
                            color: AppColors.inkFaint,
                          ),
                        ),
                    ],
                  ),
                ),
                Text(
                  money(split.amountCents, currency: currency),
                  style: AppText.number.copyWith(
                    fontSize: 12.5,
                    color: AppColors.inkSoft,
                  ),
                ),
              ],
            ),
          ),
        if (expense.notes != null && expense.notes!.isNotEmpty) ...[
          const SizedBox(height: 12),
          InfoBanner(
            icon: Icons.sticky_note_2_outlined,
            color: AppColors.sky,
            text: expense.notes!,
          ),
        ],
        const SizedBox(height: 14),
        const GlassDivider(opacity: 0.06),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: Text(
                'Logged ${timeAgo(expense.createdAt)}',
                style: const TextStyle(
                  fontSize: 10.5,
                  color: AppColors.inkFaint,
                ),
              ),
            ),
            Text(
              'You: ${money(expense.myShareCents, currency: currency)}',
              style: const TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: AppColors.mint,
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        SecondaryButton(
          label: 'Delete expense',
          icon: Icons.delete_outline_rounded,
          accent: AppColors.coral,
          onPressed: () => _delete(context),
        ),
      ],
    );
  }
}
