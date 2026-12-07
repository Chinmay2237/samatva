import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app.dart';
import '../../core/api.dart';
import '../../core/categories.dart';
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

Future<GroupDetail?> openAddExpense(
  BuildContext context,
  GroupDetail detail,
) {
  return Navigator.of(context).push<GroupDetail>(
    PageRouteBuilder<GroupDetail>(
      transitionDuration: const Duration(milliseconds: 360),
      reverseTransitionDuration: const Duration(milliseconds: 240),
      pageBuilder: (_, _, _) => AddExpenseScreen(detail: detail),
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

class AddExpenseScreen extends StatefulWidget {
  const AddExpenseScreen({super.key, required this.detail});

  final GroupDetail detail;

  @override
  State<AddExpenseScreen> createState() => _AddExpenseScreenState();
}

class _AddExpenseScreenState extends State<AddExpenseScreen> {
  final _amount = TextEditingController();
  final _description = TextEditingController();
  final _notes = TextEditingController();
  final Map<String, TextEditingController> _values = {};

  late String _paidBy;
  String _category = 'food';
  String _splitType = 'equal';
  late Set<String> _selected;
  late DateTime _spentAt;
  bool _busy = false;
  String? _error;

  String get _currency => widget.detail.group.currency;
  List<Member> get _members => widget.detail.members;
  String? get _myId => AppScope.read(context).user?.id;

  int get _amountCents => parseAmountToCents(_amount.text) ?? 0;

  @override
  void initState() {
    super.initState();
    final me = AppScope.read(context).user?.id;
    _paidBy = _members.any((m) => m.id == me) && me != null
        ? me
        : (_members.isEmpty ? '' : _members.first.id);
    _selected = _members.map((m) => m.id).toSet();
    _spentAt = DateTime.now();
    for (final member in _members) {
      _values[member.id] = TextEditingController();
    }
  }

  @override
  void dispose() {
    _amount.dispose();
    _description.dispose();
    _notes.dispose();
    for (final controller in _values.values) {
      controller.dispose();
    }
    super.dispose();
  }

  void _setSplitType(String type) {
    HapticFeedback.selectionClick();
    setState(() {
      _splitType = type;
      _error = null;
    });
    _seedValues();
  }

  /// Fills each mode with friendly starting values so nobody stares at blanks.
  void _seedValues() {
    final selected = _members.where((m) => _selected.contains(m.id)).toList();
    if (selected.isEmpty) return;
    switch (_splitType) {
      case 'exact':
        final total = _amountCents;
        final shares = _divideEqual(total, selected.length);
        for (var i = 0; i < selected.length; i++) {
          _values[selected[i].id]!.text =
              (shares[i] / 100).toStringAsFixed(2);
        }
        break;
      case 'percent':
        final even = 100 / selected.length;
        for (final member in selected) {
          _values[member.id]!.text = _trimNumber(even);
        }
        break;
      case 'shares':
        for (final member in selected) {
          _values[member.id]!.text = '1';
        }
        break;
    }
  }

  static String _trimNumber(double value) {
    if ((value - value.roundToDouble()).abs() < 0.01) {
      return value.round().toString();
    }
    return value.toStringAsFixed(1);
  }

  static List<int> _divideEqual(int total, int count) {
    if (count <= 0) return const [];
    final base = total ~/ count;
    final remainder = total - base * count;
    return List<int>.generate(
      count,
      (i) => base + (i < remainder ? 1 : 0),
    );
  }

  int get _allocatedCents {
    return _members
        .where((m) => _selected.contains(m.id))
        .fold<int>(
          0,
          (sum, m) => sum + (parseAmountToCents(_values[m.id]?.text ?? '') ?? 0),
        );
  }

  double get _percentTotal {
    return _members
        .where((m) => _selected.contains(m.id))
        .fold<double>(
          0,
          (sum, m) => sum + (double.tryParse(_values[m.id]?.text ?? '') ?? 0),
        );
  }

  double get _shareTotal {
    return _members
        .where((m) => _selected.contains(m.id))
        .fold<double>(
          0,
          (sum, m) => sum + (double.tryParse(_values[m.id]?.text ?? '') ?? 0),
        );
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _spentAt,
      firstDate: DateTime(now.year - 6),
      lastDate: now,
      helpText: 'When was it?',
    );
    if (picked != null && mounted) setState(() => _spentAt = picked);
  }

  String? _validate() {
    if (_amountCents <= 0) return 'Add an amount first.';
    if (_description.text.trim().isEmpty) return 'Give the expense a name.';
    if (_selected.isEmpty) return 'Pick at least one person to split with.';
    switch (_splitType) {
      case 'exact':
        if (_allocatedCents != _amountCents) {
          return 'Exact shares must add up to the total.';
        }
        break;
      case 'percent':
        if ((_percentTotal - 100).abs() > 0.15) {
          return 'Percentages must add up to 100%.';
        }
        break;
      case 'shares':
        if (_shareTotal <= 0) return 'Give at least one person a share.';
        break;
    }
    return null;
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    final problem = _validate();
    if (problem != null) {
      setState(() => _error = problem);
      HapticFeedback.mediumImpact();
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });

    final participants = _members
        .where((m) => _selected.contains(m.id))
        .map((m) {
      final raw = _values[m.id]?.text ?? '';
      return <String, dynamic>{
        'userId': m.id,
        if (_splitType == 'exact')
          'amountCents': parseAmountToCents(raw) ?? 0,
        if (_splitType == 'percent')
          'percent': double.tryParse(raw.trim()) ?? 0,
        if (_splitType == 'shares')
          'shares': double.tryParse(raw.trim()) ?? 0,
      };
    }).toList();

    try {
      final updated = await AppScope.read(context).addExpense(
        widget.detail.group.id,
        description: _description.text.trim(),
        amountCents: _amountCents,
        category: _category,
        paidBy: _paidBy,
        splitType: _splitType,
        participants: participants,
        notes: _notes.text,
        spentAt: _spentAt,
      );
      if (!mounted) return;
      HapticFeedback.mediumImpact();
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
        _error = 'Could not save that expense.';
        _busy = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final compact = media.size.width < 360;
    final group = widget.detail.group;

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
                            'New expense',
                            style: TextStyle(
                              fontFamily: 'Sora',
                              fontSize: 19,
                              fontWeight: FontWeight.w600,
                              letterSpacing: -0.5,
                              color: AppColors.ink,
                            ),
                          ),
                          Row(
                            children: [
                              Text(
                                group.emoji,
                                style: const TextStyle(fontSize: 11),
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  group.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AppColors.inkDim,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    if (_error != null)
                      const PillTag(
                        label: 'CHECK',
                        color: AppColors.coral,
                        icon: Icons.error_outline_rounded,
                      ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  physics: const BouncingScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(
                    20,
                    12,
                    20,
                    30 + media.viewInsets.bottom * 0.1,
                  ),
                  children: [
                    Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 620),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            AmountField(
                              controller: _amount,
                              currency: _currency,
                              fontSize: compact ? 44 : 52,
                              onChanged: (_) => setState(() {}),
                            ),
                            const SizedBox(height: 4),
                            Center(
                              child: Text(
                                'How much did it come to?',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  color: AppColors.inkFaint
                                      .withValues(alpha: 0.9),
                                ),
                              ),
                            ),
                            const SizedBox(height: 18),
                            GlassField(
                              controller: _description,
                              hint: 'What was it for?',
                              icon: Icons.receipt_long_rounded,
                              textCapitalization: TextCapitalization.sentences,
                              textInputAction: TextInputAction.next,
                              onChanged: (_) => setState(() {}),
                            ),
                            const SizedBox(height: 22),
                            const Text('CATEGORY', style: AppText.label),
                            const SizedBox(height: 9),
                            Wrap(
                              spacing: 7,
                              runSpacing: 7,
                              children: [
                                for (final meta in categories.values)
                                  _CategoryChip(
                                    meta: meta,
                                    selected: _category == meta.id,
                                    onTap: () => setState(() {
                                      _category = meta.id;
                                    }),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 22),
                            const Text('PAID BY', style: AppText.label),
                            const SizedBox(height: 9),
                            SizedBox(
                              height: 84,
                              child: ListView.separated(
                                scrollDirection: Axis.horizontal,
                                itemCount: _members.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(width: 10),
                                itemBuilder: (context, i) {
                                  final member = _members[i];
                                  final selected = _paidBy == member.id;
                                  final isMe = member.id == _myId;
                                  return ScaleTap(
                                    onTap: () => setState(() {
                                      _paidBy = member.id;
                                    }),
                                    child: AnimatedContainer(
                                      duration:
                                          const Duration(milliseconds: 200),
                                      width: 64,
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 7,
                                      ),
                                      decoration: BoxDecoration(
                                        borderRadius:
                                            BorderRadius.circular(16),
                                        color: selected
                                            ? AppColors.mint
                                                .withValues(alpha: 0.08)
                                            : Colors.transparent,
                                        border: Border.all(
                                          color: selected
                                              ? AppColors.mint
                                                  .withValues(alpha: 0.32)
                                              : Colors.white
                                                  .withValues(alpha: 0.06),
                                        ),
                                      ),
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Avatar(
                                            name: member.name,
                                            colorIndex: member.avatarColor,
                                            size: 34,
                                            ring: selected,
                                            borderColor: AppColors.mint,
                                          ),
                                          const SizedBox(height: 5),
                                          Text(
                                            isMe
                                                ? 'You'
                                                : firstName(member.name),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            textAlign: TextAlign.center,
                                            style: TextStyle(
                                              fontSize: 9.5,
                                              fontWeight: selected
                                                  ? FontWeight.w800
                                                  : FontWeight.w600,
                                              color: selected
                                                  ? AppColors.mint
                                                  : AppColors.inkDim,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                            const SizedBox(height: 22),
                            const Text('SPLIT', style: AppText.label),
                            const SizedBox(height: 9),
                            SegmentedGlass<String>(
                              options: const [
                                SegmentOption(value: 'equal', label: 'Equally'),
                                SegmentOption(value: 'exact', label: 'Exact'),
                                SegmentOption(value: 'percent', label: '%'),
                                SegmentOption(value: 'shares', label: 'Shares'),
                              ],
                              selected: _splitType,
                              onChanged: _setSplitType,
                              compact: true,
                              height: 42,
                            ),
                            const SizedBox(height: 14),
                            _buildParticipants(),
                            if (_error != null)
                              Padding(
                                padding: const EdgeInsets.only(top: 14),
                                child: InfoBanner(
                                  icon: Icons.error_outline_rounded,
                                  color: AppColors.coral,
                                  text: _error!,
                                ),
                              ),
                            const SizedBox(height: 18),
                            Row(
                              children: [
                                Expanded(
                                  child: _MetaPill(
                                    icon: Icons.calendar_today_rounded,
                                    label: shortDate(_spentAt),
                                    onTap: _pickDate,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: _MetaPill(
                                    icon: Icons.notes_rounded,
                                    label: _notes.text.trim().isEmpty
                                        ? 'Add a note'
                                        : 'Note added',
                                    onTap: _editNotes,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            if (_notes.text.trim().isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: InfoBanner(
                                  icon: Icons.sticky_note_2_outlined,
                                  color: AppColors.sky,
                                  text: _notes.text.trim(),
                                ),
                              ),
                            const SizedBox(height: 22),
                            PrimaryButton(
                              label: 'Save expense',
                              icon: Icons.check_rounded,
                              loading: _busy,
                              onPressed: _busy ? null : _save,
                            ),
                            const SizedBox(height: 10),
                            Text(
                              _splitType == 'equal'
                                  ? 'Split equally between ${_selected.length} ${_selected.length == 1 ? 'person' : 'people'}.'
                                  : 'Currency: $_currency · integer paisa math',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 10,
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

  Future<void> _editNotes() async {
    final controller = TextEditingController(text: _notes.text);
    final saved = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
        ),
        child: Align(
          alignment: Alignment.bottomCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Glass(
              radius: 28,
              blur: 26,
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
              child: SafeArea(
                top: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'A note for the split',
                      style: TextStyle(
                        fontFamily: 'Sora',
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 12),
                    GlassField(
                      controller: controller,
                      hint: 'e.g. includes the tip',
                      maxLines: 3,
                      autofocus: true,
                    ),
                    const SizedBox(height: 12),
                    PrimaryButton(
                      label: 'Add note',
                      height: 48,
                      onPressed: () => Navigator.of(sheetContext)
                          .pop(controller.text.trim()),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    controller.dispose();
    if (saved == null || !mounted) return;
    setState(() => _notes.text = saved);
  }

  Widget _buildParticipants() {
    final selectedMembers =
        _members.where((m) => _selected.contains(m.id)).toList();
    final equalShares = _divideEqual(_amountCents, selectedMembers.length);
    final currency = _currency;

    return Glass(
      radius: 22,
      blur: 0,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
      borderColor: Colors.white.withValues(alpha: 0.08),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'SPLIT BETWEEN · ${_selected.length}',
                  style: AppText.label.copyWith(fontSize: 9),
                ),
              ),
              if (_splitType == 'percent')
                _TotalChip(
                  ok: (_percentTotal - 100).abs() <= 0.15,
                  text: '${_trimNumber(_percentTotal)}%',
                ),
              if (_splitType == 'exact')
                _TotalChip(
                  ok: _allocatedCents == _amountCents,
                  text: money(
                    _amountCents - _allocatedCents,
                    currency: currency,
                  ),
                  prefix: _allocatedCents == _amountCents ? 'balanced' : 'left',
                ),
              if (_splitType == 'shares')
                _TotalChip(ok: _shareTotal > 0, text: _trimNumber(_shareTotal)),
              const SizedBox(width: 2),
              TextArrowButton(
                label: _selected.length == _members.length ? 'None' : 'All',
                color: AppColors.inkDim,
                onTap: () => setState(() {
                  if (_selected.length == _members.length) {
                    _selected.clear();
                  } else {
                    _selected = _members.map((m) => m.id).toSet();
                  }
                }),
              ),
            ],
          ),
          const SizedBox(height: 4),
          for (var i = 0; i < _members.length; i++) ...[
            if (i > 0) const GlassDivider(opacity: 0.04),
            _participantRow(
              member: _members[i],
              equalShares: equalShares,
              selectedMembers: selectedMembers,
            ),
          ],
        ],
      ),
    );
  }

  Widget _participantRow({
    required Member member,
    required List<int> equalShares,
    required List<Member> selectedMembers,
  }) {
    final selected = _selected.contains(member.id);
    final isMe = member.id == _myId;
    Widget? trailing;

    if (selected) {
      switch (_splitType) {
        case 'equal':
          final shareIndex = selectedMembers.indexWhere((m) => m.id == member.id);
          trailing = Text(
            money(
              shareIndex >= 0 && shareIndex < equalShares.length
                  ? equalShares[shareIndex]
                  : 0,
              currency: _currency,
            ),
            style: AppText.number.copyWith(
              fontSize: 12.5,
              color: AppColors.inkSoft,
            ),
          );
          break;
        case 'exact':
          trailing = SizedBox(
            width: 96,
            child: GlassField(
              controller: _values[member.id],
              hint: '0',
              prefixText: currencySymbol(_currency),
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              textInputAction: TextInputAction.next,
              onChanged: (_) => setState(() {}),
            ),
          );
          break;
        case 'percent':
          trailing = Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 56,
                child: GlassField(
                  controller: _values[member.id],
                  hint: '0',
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  textInputAction: TextInputAction.next,
                  onChanged: (_) => setState(() {}),
                ),
              ),
              const SizedBox(width: 5),
              const Text(
                '%',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.inkDim,
                ),
              ),
            ],
          );
          break;
        case 'shares':
          trailing = _SharesStepper(
            controller: _values[member.id]!,
            onChanged: () => setState(() {}),
          );
          break;
      }
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          ScaleTap(
            haptics: false,
            onTap: () => setState(() {
              if (selected) {
                _selected.remove(member.id);
              } else {
                _selected.add(member.id);
              }
            }),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(7),
                color: selected
                    ? AppColors.mint.withValues(alpha: 0.18)
                    : Colors.white.withValues(alpha: 0.03),
                border: Border.all(
                  color: selected
                      ? AppColors.mint.withValues(alpha: 0.6)
                      : Colors.white.withValues(alpha: 0.14),
                  width: 1.3,
                ),
              ),
              child: selected
                  ? const Icon(
                      Icons.check_rounded,
                      size: 14,
                      color: AppColors.mint,
                    )
                  : null,
            ),
          ),
          const SizedBox(width: 10),
          Avatar(
            name: member.name,
            colorIndex: member.avatarColor,
            size: 32,
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              isMe ? '${member.name} (you)' : member.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: selected ? AppColors.ink : AppColors.inkDim,
              ),
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: 6),
            trailing,
          ],
        ],
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    required this.meta,
    required this.selected,
    required this.onTap,
  });

  final CategoryMeta meta;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ScaleTap(
      onTap: onTap,
      haptics: false,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: selected
              ? meta.color.withValues(alpha: 0.14)
              : Colors.white.withValues(alpha: 0.03),
          borderRadius: BorderRadius.circular(11),
          border: Border.all(
            color: selected
                ? meta.color.withValues(alpha: 0.4)
                : Colors.white.withValues(alpha: 0.07),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              meta.icon,
              size: 13,
              color: selected ? meta.color : AppColors.inkDim,
            ),
            const SizedBox(width: 5),
            Text(
              meta.label,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                color: selected ? meta.color : AppColors.inkDim,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MetaPill extends StatelessWidget {
  const _MetaPill({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ScaleTap(
      onTap: onTap,
      haptics: false,
      child: Glass(
        radius: 13,
        blur: 0,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        borderColor: Colors.white.withValues(alpha: 0.07),
        child: Row(
          children: [
            Icon(icon, size: 14, color: AppColors.inkDim),
            const SizedBox(width: 7),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppColors.inkSoft,
                ),
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              size: 14,
              color: AppColors.inkFaint,
            ),
          ],
        ),
      ),
    );
  }
}

class _TotalChip extends StatelessWidget {
  const _TotalChip({
    required this.ok,
    required this.text,
    this.prefix,
  });

  final bool ok;
  final String text;
  final String? prefix;

  @override
  Widget build(BuildContext context) {
    final color = ok ? AppColors.mint : AppColors.coral;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Text(
        prefix == null ? text : '$prefix $text',
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w800,
          color: color,
        ),
      ),
    );
  }
}

class _SharesStepper extends StatelessWidget {
  const _SharesStepper({required this.controller, required this.onChanged});

  final TextEditingController controller;
  final VoidCallback onChanged;

  double get _value => double.tryParse(controller.text) ?? 0;

  void _bump(double delta) {
    final next = (_value + delta).clamp(0.0, 99.0);
    controller.text = _trim(next);
    onChanged();
  }

  static String _trim(double value) {
    if ((value - value.roundToDouble()).abs() < 0.01) {
      return value.round().toString();
    }
    return value.toStringAsFixed(1);
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _StepButton(
          icon: Icons.remove_rounded,
          onTap: _value > 0 ? () => _bump(-1) : null,
        ),
        SizedBox(
          width: 30,
          child: Text(
            _trim(_value),
            textAlign: TextAlign.center,
            style: AppText.number.copyWith(fontSize: 13),
          ),
        ),
        _StepButton(
          icon: Icons.add_rounded,
          onTap: () => _bump(1),
        ),
      ],
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({required this.icon, this.onTap});

  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return ScaleTap(
      onTap: onTap,
      haptics: false,
      scale: 0.9,
      child: Container(
        width: 25,
        height: 25,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
        ),
        child: Icon(
          icon,
          size: 14,
          color: onTap == null ? AppColors.inkFaint : AppColors.inkSoft,
        ),
      ),
    );
  }
}
