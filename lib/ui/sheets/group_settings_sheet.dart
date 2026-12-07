import 'package:flutter/material.dart';

import '../../app.dart';
import '../../core/api.dart';
import '../../core/format.dart';
import '../../core/models.dart';
import '../../core/theme.dart';
import '../widgets/avatar.dart';
import '../widgets/buttons.dart';
import '../widgets/common.dart';
import '../widgets/fields.dart';
import '../widgets/glass.dart';
import '../widgets/motion.dart';

class GroupSettingsResult {
  const GroupSettingsResult({this.detail, this.closed = false});

  final GroupDetail? detail;
  final bool closed;
}

Future<GroupSettingsResult?> showGroupSettings(
  BuildContext context,
  GroupDetail detail,
) {
  return showGlassSheet<GroupSettingsResult>(
    context: context,
    title: 'Circle settings',
    subtitle: detail.group.name,
    expand: true,
    child: _GroupSettingsBody(initial: detail),
  );
}

class _GroupSettingsBody extends StatefulWidget {
  const _GroupSettingsBody({required this.initial});

  final GroupDetail initial;

  @override
  State<_GroupSettingsBody> createState() => _GroupSettingsBodyState();
}

class _GroupSettingsBodyState extends State<_GroupSettingsBody> {
  late GroupDetail _detail = widget.initial;
  late final TextEditingController _name =
      TextEditingController(text: widget.initial.group.name);
  late final TextEditingController _budget = TextEditingController(
    text: widget.initial.group.budgetCents == null
        ? ''
        : (widget.initial.group.budgetCents! / 100).toStringAsFixed(0),
  );
  final _email = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _budget.dispose();
    _email.dispose();
    super.dispose();
  }

  Future<void> _run(
    Future<GroupDetail> Function() action, {
    required String success,
  }) async {
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final updated = await action();
      if (!mounted) return;
      setState(() {
        _detail = updated;
        _busy = false;
      });
      showSnack(context, success);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _busy = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'That did not work. Try again.';
        _busy = false;
      });
    }
  }

  Future<void> _saveName() async {
    final value = _name.text.trim();
    if (value.isEmpty) {
      setState(() => _error = 'Give the circle a name.');
      return;
    }
    await _run(
      () => AppScope.read(context).updateGroup(
            _detail.group.id,
            {'name': value},
          ),
      success: 'Circle renamed',
    );
  }

  Future<void> _saveBudget() async {
    final raw = _budget.text.trim();
    final cents = raw.isEmpty ? null : parseAmountToCents(raw);
    if (raw.isNotEmpty && cents == null) {
      setState(() => _error = 'That budget does not look like a number.');
      return;
    }
    await _run(
      () => AppScope.read(context).updateGroup(
            _detail.group.id,
            {'budgetCents': cents ?? 0},
          ),
      success: 'Budget updated',
    );
  }

  Future<void> _addMember() async {
    final email = _email.text.trim();
    if (!email.contains('@')) {
      setState(() => _error = 'Enter a valid email address.');
      return;
    }
    await _run(
      () => AppScope.read(context).addMember(_detail.group.id, email),
      success: 'Friend added to the circle',
    );
    if (mounted) _email.clear();
  }

  Future<void> _closeCircle() async {
    final isCreator =
        AppScope.read(context).user?.id == _detail.group.createdBy;
    final ok = await showGlassConfirm(
      context: context,
      title: isCreator ? 'Delete this circle?' : 'Leave this circle?',
      message: isCreator
          ? 'Every expense, split and settlement in “${_detail.group.name}” will be erased. This cannot be undone.'
          : 'Your membership ends here. Past expenses stay in the circle for everyone else.',
      confirmText: isCreator ? 'Delete forever' : 'Leave',
      destructive: true,
      icon: Icons.delete_forever_rounded,
    );
    if (!ok || !mounted) return;
    setState(() => _busy = true);
    try {
      await AppScope.read(context).leaveGroup(
        _detail.group.id,
        delete: isCreator,
      );
      if (!mounted) return;
      Navigator.of(context).pop(const GroupSettingsResult(closed: true));
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = e is ApiException ? e.message : 'Could not leave the circle.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final group = _detail.group;
    final currency = group.currency;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Glass(
          radius: 20,
          blur: 0,
          padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
          borderColor: AppColors.mint.withValues(alpha: 0.16),
          tint: AppColors.mint,
          child: Row(
            children: [
              const Icon(Icons.tag_rounded, size: 20, color: AppColors.mint),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('INVITE CODE', style: AppText.label),
                    const SizedBox(height: 3),
                    Text(
                      group.inviteCode,
                      style: AppText.number.copyWith(
                        fontSize: 22,
                        letterSpacing: 2,
                        color: AppColors.mint,
                      ),
                    ),
                  ],
                ),
              ),
              GlassIconButton(
                icon: Icons.copy_rounded,
                size: 38,
                iconSize: 17,
                onTap: () => copyToClipboard(
                  context,
                  group.inviteCode,
                  label: 'Invite code copied',
                ),
              ),
              const SizedBox(width: 8),
              GlassIconButton(
                icon: Icons.share_rounded,
                size: 38,
                iconSize: 17,
                onTap: () {
                  final base = AppScope.read(context).api.baseUrl;
                  copyToClipboard(
                    context,
                    'Join my Samatva circle "${group.name}"!\n'
                    'Invite code: ${group.inviteCode}\n\n'
                    '1. Install Samatva\n'
                    '2. Profile → Server, set: $base\n'
                    '3. Circles → Join with code, enter '
                    '${group.inviteCode}',
                    label: 'Invite message copied',
                  );
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Share the code — the share button copies a ready-made invite '
          'with steps and the server address.',
          style: TextStyle(
            fontSize: 10.5,
            height: 1.5,
            color: AppColors.inkFaint.withValues(alpha: 0.9),
          ),
        ),
        const SizedBox(height: 22),
        const Text('NAME', style: AppText.label),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: GlassField(
                controller: _name,
                hint: 'Circle name',
                icon: Icons.drive_file_rename_outline_rounded,
                enabled: !_busy,
                onSubmitted: (_) => _saveName(),
              ),
            ),
            const SizedBox(width: 8),
            GlassIconButton(
              icon: Icons.check_rounded,
              onTap: _busy ? null : _saveName,
              tooltip: 'Save name',
            ),
          ],
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            const Expanded(child: Text('BUDGET', style: AppText.label)),
            Text(
              group.budgetCents == null ? 'not set' : 'per circle',
              style: const TextStyle(
                fontSize: 10,
                color: AppColors.inkFaint,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: GlassField(
                controller: _budget,
                hint: 'Optional, e.g. 60000',
                icon: Icons.savings_outlined,
                prefixText: currencySymbol(currency),
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                enabled: !_busy,
                onSubmitted: (_) => _saveBudget(),
              ),
            ),
            const SizedBox(width: 8),
            GlassIconButton(
              icon: Icons.check_rounded,
              onTap: _busy ? null : _saveBudget,
              tooltip: 'Save budget',
            ),
          ],
        ),
        const SizedBox(height: 22),
        Row(
          children: [
            Expanded(
              child: Text(
                'MEMBERS · ${_detail.members.length}',
                style: AppText.label,
              ),
            ),
            if (_detail.members.any((m) => m.placeholder))
              const PillTag(label: 'INVITES PENDING', color: AppColors.amber),
          ],
        ),
        const SizedBox(height: 6),
        for (final member in _detail.members)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              children: [
                Avatar(
                  name: member.name,
                  colorIndex: member.avatarColor,
                  size: 34,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        member.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink,
                        ),
                      ),
                      Text(
                        member.email,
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
                if (member.placeholder)
                  const PillTag(label: 'INVITED', color: AppColors.amber)
                else if (member.id == group.createdBy)
                  const PillTag(label: 'CREATOR', color: AppColors.iris),
              ],
            ),
          ),
        const SizedBox(height: 14),
        const Text('ADD A FRIEND', style: AppText.label),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: GlassField(
                controller: _email,
                hint: 'friend@email.com',
                icon: Icons.alternate_email_rounded,
                keyboardType: TextInputType.emailAddress,
                enabled: !_busy,
                autofillHints: const [],
                onSubmitted: (_) => _addMember(),
              ),
            ),
            const SizedBox(width: 8),
            GlassIconButton(
              icon: Icons.person_add_alt_1_rounded,
              onTap: _busy ? null : _addMember,
              tooltip: 'Add member',
            ),
          ],
        ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(
              _error!,
              style: const TextStyle(
                fontSize: 11.5,
                height: 1.4,
                fontWeight: FontWeight.w600,
                color: AppColors.coral,
              ),
            ),
          ),
        const SizedBox(height: 22),
        const GlassDivider(opacity: 0.06),
        const SizedBox(height: 14),
        ScaleTap(
          onTap: _busy ? null : () => _closeCircle(),
          child: Row(
            children: [
              const Icon(
                Icons.logout_rounded,
                size: 17,
                color: AppColors.coral,
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  AppScope.read(context).user?.id == group.createdBy
                      ? 'Delete this circle'
                      : 'Leave this circle',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.coral,
                  ),
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                size: 17,
                color: AppColors.coral,
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
      ],
    );
  }
}
