import 'package:flutter/material.dart';

import '../../app.dart';
import '../../core/api.dart';
import '../../core/format.dart';
import '../../core/models.dart';
import '../../core/theme.dart';
import '../widgets/aurora_background.dart';
import '../widgets/avatar.dart';
import '../widgets/buttons.dart';
import '../widgets/cards.dart';
import '../widgets/common.dart';
import '../widgets/fields.dart';
import '../widgets/glass.dart';
import '../widgets/motion.dart';

Future<GroupDetail?> openSettleUp(
  BuildContext context,
  GroupDetail detail, {
  Member? presetFrom,
  Member? presetTo,
  int? presetAmount,
}) {
  return Navigator.of(context).push<GroupDetail>(
    PageRouteBuilder<GroupDetail>(
      transitionDuration: const Duration(milliseconds: 340),
      reverseTransitionDuration: const Duration(milliseconds: 240),
      pageBuilder: (_, _, _) => SettleScreen(
        detail: detail,
        presetFrom: presetFrom,
        presetTo: presetTo,
        presetAmount: presetAmount,
      ),
      transitionsBuilder: (context, animation, secondary, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.08),
            end: Offset.zero,
          ).animate(curved),
          child: FadeTransition(opacity: curved, child: child),
        );
      },
    ),
  );
}

class SettleScreen extends StatefulWidget {
  const SettleScreen({
    super.key,
    required this.detail,
    this.presetFrom,
    this.presetTo,
    this.presetAmount,
  });

  final GroupDetail detail;
  final Member? presetFrom;
  final Member? presetTo;
  final int? presetAmount;

  @override
  State<SettleScreen> createState() => _SettleScreenState();
}

class _SettleScreenState extends State<SettleScreen> {
  final _amount = TextEditingController();
  final _note = TextEditingController();
  late Member? _from;
  late Member? _to;
  bool _busy = false;
  String? _error;

  String get _currency => widget.detail.group.currency;

  @override
  void initState() {
    super.initState();
    final me = AppScope.read(context).user?.id;
    final members = widget.detail.members;
    final mine = members.where((m) => m.id == me).toList();
    _from = widget.presetFrom ?? (mine.isEmpty ? null : mine.first);
    _to = widget.presetTo;
    if (_to == null || _to?.id == _from?.id) {
      final suggestion = widget.detail.settlePlan
          .where((item) => item.from.id == _from?.id)
          .toList();
      if (suggestion.isNotEmpty) {
        _to = suggestion.first.to;
      } else {
        final others =
            members.where((m) => m.id != _from?.id).toList();
        _to = others.isEmpty ? null : others.first;
      }
    }
    final cents = widget.presetAmount ??
        (_from?.balanceCents != null && _from!.balanceCents < 0
            ? -_from!.balanceCents
            : 0);
    if (cents > 0) {
      _amount.text = (cents / 100).toStringAsFixed(cents % 100 == 0 ? 0 : 2);
    }
  }

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _choose({required bool payer}) async {
    final choice = await _pickMember(payer ? _from : _to);
    if (choice == null || !mounted) return;
    setState(() {
      if (payer) {
        _from = choice;
        if (_to?.id == choice.id) _to = null;
      } else {
        _to = choice;
        if (_from?.id == choice.id) _from = null;
      }
      _error = null;
    });
    if (_from == null || _to == null) {
      final others = widget.detail.members
          .where((m) => m.id != (payer ? _from?.id : _to?.id))
          .toList();
      if (others.isNotEmpty) {
        setState(() {
          if (payer) {
            _to ??= others.first;
          } else {
            _from ??= others.first;
          }
        });
      }
    }
  }

  Future<Member?> _pickMember(Member? current) {
    return showGlassSheet<Member>(
      context: context,
      title: 'Choose a member',
      subtitle: widget.detail.group.name,
      child: Column(
        children: [
          for (final member in widget.detail.members)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: ScaleTap(
                onTap: () => Navigator.of(context).pop(member),
                child: Glass(
                  radius: 14,
                  blur: 0,
                  tint: member.id == current?.id
                      ? AppColors.mint
                      : null,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  child: Row(
                    children: [
                      Avatar(
                        name: member.name,
                        colorIndex: member.avatarColor,
                        size: 34,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          member.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.ink,
                          ),
                        ),
                      ),
                      Text(
                        signedMoney(
                          member.balanceCents,
                          currency: _currency,
                        ),
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: member.balanceCents >= 0
                              ? AppColors.mint
                              : AppColors.coral,
                        ),
                      ),
                      if (member.id == current?.id) ...[
                        const SizedBox(width: 6),
                        const Icon(
                          Icons.check_circle_rounded,
                          size: 15,
                          color: AppColors.mint,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    final amount = parseAmountToCents(_amount.text) ?? 0;
    String? problem;
    if (_from == null || _to == null) {
      problem = 'Choose who is paying whom.';
    } else if (_from!.id == _to!.id) {
      problem = 'A settlement needs two different people.';
    } else if (amount <= 0) {
      problem = 'Add the amount that changed hands.';
    }
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final updated = await AppScope.read(context).settle(
        widget.detail.group.id,
        fromUserId: _from!.id,
        toUserId: _to!.id,
        amountCents: amount,
        note: _note.text,
      );
      if (!mounted) return;
      Navigator.of(context).pop(updated);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _busy = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Could not record that settlement.';
        _busy = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width < 360;
    final plan = widget.detail.settlePlan;

    return Scaffold(
      backgroundColor: AppColors.bg,
      resizeToAvoidBottomInset: true,
      body: AuroraBackground(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                child: Row(
                  children: [
                    GlassIconButton(
                      icon: Icons.close_rounded,
                      onTap: _busy
                          ? null
                          : () => Navigator.of(context).maybePop(),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Settle up',
                            style: TextStyle(
                              fontFamily: 'Sora',
                              fontSize: 19,
                              fontWeight: FontWeight.w600,
                              letterSpacing: -0.5,
                              color: AppColors.ink,
                            ),
                          ),
                          Text(
                            '${widget.detail.group.emoji} ${widget.detail.group.name}',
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
                    const PillTag(
                      label: 'NOT AN EXPENSE',
                      color: AppColors.iris,
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  physics: const BouncingScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(
                    20,
                    18,
                    20,
                    30 + MediaQuery.viewInsetsOf(context).bottom * 0.1,
                  ),
                  children: [
                    Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 560),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            AmountField(
                              controller: _amount,
                              currency: _currency,
                              fontSize: compact ? 44 : 52,
                            ),
                            const SizedBox(height: 4),
                            const Center(
                              child: Text(
                                'How much changed hands?',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  color: AppColors.inkFaint,
                                ),
                              ),
                            ),
                            const SizedBox(height: 22),
                            Row(
                              children: [
                                Expanded(
                                  child: _PersonCard(
                                    label: 'FROM',
                                    member: _from,
                                    accent: AppColors.coral,
                                    currency: _currency,
                                    onTap: () => _choose(payer: true),
                                  ),
                                ),
                                Padding(
                                  padding:
                                      const EdgeInsets.symmetric(horizontal: 8),
                                  child: Column(
                                    children: [
                                      const Icon(
                                        Icons.arrow_forward_rounded,
                                        size: 16,
                                        color: AppColors.inkFaint,
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        'pays',
                                        style: TextStyle(
                                          fontSize: 8.5,
                                          color: AppColors.inkFaint
                                              .withValues(alpha: 0.9),
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Expanded(
                                  child: _PersonCard(
                                    label: 'TO',
                                    member: _to,
                                    accent: AppColors.mint,
                                    currency: _currency,
                                    onTap: () => _choose(payer: false),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            GlassField(
                              controller: _note,
                              hint: 'Note (optional) — UPI, cash, brunch',
                              icon: Icons.sticky_note_2_outlined,
                              textCapitalization: TextCapitalization.sentences,
                              enabled: !_busy,
                            ),
                            if (plan.isNotEmpty) ...[
                              const SizedBox(height: 22),
                              const Text(
                                'SUGGESTED TRANSFERS',
                                style: AppText.label,
                              ),
                              const SizedBox(height: 8),
                              Glass(
                                radius: 18,
                                blur: 0,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 4,
                                ),
                                child: Column(
                                  children: [
                                    for (var i = 0; i < plan.length; i++)
                                      Column(
                                        children: [
                                          if (i > 0)
                                            const GlassDivider(opacity: 0.05),
                                          ScaleTap(
                                            haptics: false,
                                            onTap: () => setState(() {
                                              _from = plan[i].from;
                                              _to = plan[i].to;
                                              _amount.text = (plan[i]
                                                          .amountCents /
                                                      100)
                                                  .toStringAsFixed(plan[i]
                                                              .amountCents %
                                                          100 ==
                                                      0
                                                      ? 0
                                                      : 2);
                                              _error = null;
                                            }),
                                            child: Padding(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                vertical: 10,
                                              ),
                                              child: Row(
                                                children: [
                                                  Avatar(
                                                    name: plan[i].from.name,
                                                    colorIndex: plan[i]
                                                        .from
                                                        .avatarColor,
                                                    size: 28,
                                                  ),
                                                  const SizedBox(width: 6),
                                                  Expanded(
                                                    child: Text(
                                                      '${firstName(plan[i].from.name)} → ${firstName(plan[i].to.name)}',
                                                      maxLines: 1,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                      style: const TextStyle(
                                                        fontSize: 12,
                                                        fontWeight:
                                                            FontWeight.w700,
                                                        color: AppColors.ink,
                                                      ),
                                                    ),
                                                  ),
                                                  Text(
                                                    money(
                                                      plan[i].amountCents,
                                                      currency: _currency,
                                                    ),
                                                    style: AppText.number
                                                        .copyWith(
                                                      fontSize: 12,
                                                      color: AppColors.mint,
                                                    ),
                                                  ),
                                                  const SizedBox(width: 4),
                                                  const Icon(
                                                    Icons
                                                        .keyboard_return_rounded,
                                                    size: 13,
                                                    color: AppColors.inkFaint,
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                  ],
                                ),
                              ),
                            ],
                            if (_error != null) ...[
                              const SizedBox(height: 14),
                              InfoBanner(
                                icon: Icons.error_outline_rounded,
                                color: AppColors.coral,
                                text: _error!,
                              ),
                            ],
                            const SizedBox(height: 22),
                            PrimaryButton(
                              label: 'Record settlement',
                              icon: Icons.handshake_rounded,
                              loading: _busy,
                              onPressed: _busy ? null : _save,
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              'Settlements are logged as their own event. They reduce what is owed without touching the expense history.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 10,
                                height: 1.5,
                                color: AppColors.inkFaint,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PersonCard extends StatelessWidget {
  const _PersonCard({
    required this.label,
    required this.member,
    required this.accent,
    required this.currency,
    required this.onTap,
  });

  final String label;
  final Member? member;
  final Color accent;
  final String currency;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ScaleTap(
      onTap: onTap,
      haptics: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
        decoration: BoxDecoration(
          color: accent.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: accent.withValues(alpha: 0.18)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: AppText.label.copyWith(
                fontSize: 8.5,
                color: accent.withValues(alpha: 0.85),
              ),
            ),
            const SizedBox(height: 7),
            Row(
              children: [
                if (member != null)
                  Avatar(
                    name: member!.name,
                    colorIndex: member!.avatarColor,
                    size: 34,
                  )
                else
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withValues(alpha: 0.05),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.10),
                      ),
                    ),
                    child: const Icon(
                      Icons.person_add_alt_1_rounded,
                      size: 15,
                      color: AppColors.inkFaint,
                    ),
                  ),
                const SizedBox(width: 9),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        member == null ? 'Select' : firstName(member!.name),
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
                        member == null
                            ? 'member'
                            : signedMoney(
                                member!.balanceCents,
                                currency: currency,
                              ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 9.5,
                          color: AppColors.inkFaint,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.unfold_more_rounded,
                  size: 14,
                  color: accent.withValues(alpha: 0.7),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
