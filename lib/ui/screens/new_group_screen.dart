import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app.dart';
import '../../core/api.dart';
import '../../core/categories.dart';
import '../../core/format.dart';
import '../../core/models.dart';
import '../../core/theme.dart';
import '../nav.dart';
import '../widgets/aurora_background.dart';
import '../widgets/avatar.dart';
import '../widgets/buttons.dart';
import '../widgets/cards.dart';
import '../widgets/common.dart';
import '../widgets/fields.dart';
import '../widgets/motion.dart';
import 'group_screen.dart';

Future<GroupDetail?> startNewGroup(BuildContext context) async {
  final created = await pushScreen<GroupDetail>(
    context,
    const NewGroupScreen(),
  );
  if (created != null && context.mounted) {
    await openGroup(context, created);
  }
  return created;
}

class NewGroupScreen extends StatefulWidget {
  const NewGroupScreen({super.key});

  @override
  State<NewGroupScreen> createState() => _NewGroupScreenState();
}

class _NewGroupScreenState extends State<NewGroupScreen> {
  final _name = TextEditingController();
  final _budget = TextEditingController();
  final _email = TextEditingController();
  final _emails = <String>[];

  String _emoji = '✈️';
  int _cover = 0;
  String _currency = 'INR';
  bool _busy = false;
  String? _error;

  static const _currencies = ['INR', 'USD', 'EUR', 'GBP', 'AED', 'SGD'];

  @override
  void dispose() {
    _name.dispose();
    _budget.dispose();
    _email.dispose();
    super.dispose();
  }

  void _addEmail() {
    final value = _email.text.trim().toLowerCase();
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value)) {
      setState(() => _error = 'That email does not look right.');
      return;
    }
    if (_emails.contains(value)) {
      setState(() => _error = 'That friend is already on the list.');
      return;
    }
    HapticFeedback.selectionClick();
    setState(() {
      _emails.add(value);
      _email.clear();
      _error = null;
    });
  }

  Future<void> _create() async {
    FocusScope.of(context).unfocus();
    final name = _name.text.trim();
    if (name.length < 2) {
      setState(() => _error = 'Give your circle a name.');
      return;
    }
    final budget = _budget.text.trim().isEmpty
        ? null
        : parseAmountToCents(_budget.text);
    if (_budget.text.trim().isNotEmpty && budget == null) {
      setState(() => _error = 'That budget is not a number.');
      return;
    }
    if (_email.text.trim().isNotEmpty) _addEmail();

    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final detail = await AppScope.read(context).createGroup(
        name: name,
        emoji: _emoji,
        cover: _cover,
        currency: _currency,
        budgetCents: budget,
        memberEmails: List.of(_emails),
      );
      if (!mounted) return;
      HapticFeedback.mediumImpact();
      Navigator.of(context).pop(detail);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _busy = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Could not create that circle.';
        _busy = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.cover(_cover);
    final accent = AppColors.coverAccent(_cover);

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
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'New circle',
                            style: TextStyle(
                              fontFamily: 'Sora',
                              fontSize: 19,
                              fontWeight: FontWeight.w600,
                              letterSpacing: -0.5,
                              color: AppColors.ink,
                            ),
                          ),
                          Text(
                            'A trip, a flat, a standing brunch',
                            style: TextStyle(
                              fontSize: 11,
                              color: AppColors.inkDim,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const PillTag(label: 'INVITE LATER TOO', color: AppColors.iris),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  physics: const BouncingScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(
                    20,
                    14,
                    20,
                    30 + MediaQuery.viewInsetsOf(context).bottom * 0.1,
                  ),
                  children: [
                    Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 620),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Container(
                              padding: const EdgeInsets.fromLTRB(18, 20, 18, 20),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(26),
                                gradient: LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: colors,
                                ),
                                border: Border.all(
                                  color: accent.withValues(alpha: 0.22),
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: accent.withValues(alpha: 0.16),
                                    blurRadius: 40,
                                    offset: const Offset(0, 18),
                                  ),
                                ],
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 58,
                                    height: 58,
                                    decoration: BoxDecoration(
                                      color: Colors.black.withValues(alpha: 0.22),
                                      borderRadius: BorderRadius.circular(18),
                                      border: Border.all(
                                        color: Colors.white.withValues(alpha: 0.12),
                                      ),
                                    ),
                                    alignment: Alignment.center,
                                    child: Text(
                                      _emoji,
                                      style: const TextStyle(fontSize: 28),
                                    ),
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          _name.text.trim().isEmpty
                                              ? 'Your next adventure'
                                              : _name.text.trim(),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontFamily: 'Sora',
                                            fontSize: 20,
                                            fontWeight: FontWeight.w600,
                                            letterSpacing: -0.6,
                                            color: AppColors.ink,
                                          ),
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          '${currencySymbol(_currency)} $_currency · just you for now',
                                          style: TextStyle(
                                            fontSize: 11,
                                            color: Colors.white
                                                .withValues(alpha: 0.55),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 20),
                            GlassField(
                              controller: _name,
                              label: 'Circle name',
                              hint: 'Goa Trip ’27',
                              icon: Icons.edit_rounded,
                              textCapitalization: TextCapitalization.words,
                              textInputAction: TextInputAction.next,
                              enabled: !_busy,
                              onChanged: (_) => setState(() {}),
                            ),
                            const SizedBox(height: 20),
                            const Text('MOOD', style: AppText.label),
                            const SizedBox(height: 8),
                            SizedBox(
                              height: 46,
                              child: ListView.separated(
                                scrollDirection: Axis.horizontal,
                                itemCount: tripEmojis.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(width: 6),
                                itemBuilder: (context, i) {
                                  final emoji = tripEmojis[i];
                                  final selected = _emoji == emoji;
                                  return ScaleTap(
                                    haptics: false,
                                    onTap: () => setState(() => _emoji = emoji),
                                    child: AnimatedContainer(
                                      duration:
                                          const Duration(milliseconds: 180),
                                      width: 46,
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        color: selected
                                            ? accent.withValues(alpha: 0.16)
                                            : Colors.white
                                                .withValues(alpha: 0.03),
                                        borderRadius: BorderRadius.circular(13),
                                        border: Border.all(
                                          color: selected
                                              ? accent.withValues(alpha: 0.5)
                                              : Colors.white
                                                  .withValues(alpha: 0.07),
                                        ),
                                      ),
                                      child: Text(
                                        emoji,
                                        style: const TextStyle(fontSize: 21),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                            const SizedBox(height: 20),
                            const Text('COVER', style: AppText.label),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                for (var i = 0; i < AppColors.coverGradients.length; i++)
                                  Expanded(
                                    child: Padding(
                                      padding: EdgeInsets.only(
                                        right: i ==
                                                AppColors.coverGradients.length - 1
                                            ? 0
                                            : 6,
                                      ),
                                      child: ScaleTap(
                                        haptics: false,
                                        onTap: () =>
                                            setState(() => _cover = i),
                                        child: AnimatedContainer(
                                          duration: const Duration(
                                            milliseconds: 180,
                                          ),
                                          height: 34,
                                          decoration: BoxDecoration(
                                            borderRadius:
                                                BorderRadius.circular(9),
                                            gradient: LinearGradient(
                                              begin: Alignment.topLeft,
                                              end: Alignment.bottomRight,
                                              colors: AppColors.cover(i),
                                            ),
                                            border: Border.all(
                                              color: _cover == i
                                                  ? Colors.white
                                                      .withValues(alpha: 0.85)
                                                  : Colors.white
                                                      .withValues(alpha: 0.06),
                                              width: _cover == i ? 1.6 : 1,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 20),
                            const Text('CURRENCY', style: AppText.label),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 7,
                              runSpacing: 7,
                              children: [
                                for (final code in _currencies)
                                  ScaleTap(
                                    haptics: false,
                                    onTap: () =>
                                        setState(() => _currency = code),
                                    child: AnimatedContainer(
                                      duration:
                                          const Duration(milliseconds: 180),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 8,
                                      ),
                                      decoration: BoxDecoration(
                                        color: _currency == code
                                            ? AppColors.mint
                                                .withValues(alpha: 0.10)
                                            : Colors.white
                                                .withValues(alpha: 0.03),
                                        borderRadius:
                                            BorderRadius.circular(10),
                                        border: Border.all(
                                          color: _currency == code
                                              ? AppColors.mint
                                                  .withValues(alpha: 0.35)
                                              : Colors.white
                                                  .withValues(alpha: 0.07),
                                        ),
                                      ),
                                      child: Text(
                                        '$code  ${currencySymbol(code)}',
                                        style: TextStyle(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w700,
                                          color: _currency == code
                                              ? AppColors.mint
                                              : AppColors.inkDim,
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 20),
                            GlassField(
                              controller: _budget,
                              label: 'Budget (optional)',
                              hint: '60000',
                              icon: Icons.savings_outlined,
                              prefixText: currencySymbol(_currency),
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              enabled: !_busy,
                            ),
                            const SizedBox(height: 20),
                            const Text('TRAVELLERS', style: AppText.label),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  child: GlassField(
                                    controller: _email,
                                    hint: 'friend@email.com',
                                    icon: Icons.alternate_email_rounded,
                                    keyboardType: TextInputType.emailAddress,
                                    textInputAction: TextInputAction.done,
                                    enabled: !_busy,
                                    autofillHints: const [],
                                    onSubmitted: (_) => _addEmail(),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                GlassIconButton(
                                  icon: Icons.add_rounded,
                                  onTap: _busy ? null : _addEmail,
                                  tooltip: 'Add traveller',
                                ),
                              ],
                            ),
                            if (_emails.isNotEmpty) ...[
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 7,
                                runSpacing: 7,
                                children: [
                                  for (final email in _emails)
                                    InputChip(
                                      label: Text(email),
                                      labelStyle: const TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.inkSoft,
                                      ),
                                      avatar: Avatar(
                                        name: email.split('@').first,
                                        colorIndex: email.length % 6,
                                        size: 20,
                                      ),
                                      onDeleted: _busy
                                          ? null
                                          : () => setState(
                                                () => _emails.remove(email),
                                              ),
                                      deleteIcon: const Icon(
                                        Icons.close_rounded,
                                        size: 14,
                                        color: AppColors.inkDim,
                                      ),
                                      backgroundColor: Colors.white
                                          .withValues(alpha: 0.04),
                                      side: BorderSide(
                                        color: Colors.white
                                            .withValues(alpha: 0.08),
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius:
                                            BorderRadius.circular(10),
                                      ),
                                    ),
                                ],
                              ),
                            ],
                            const SizedBox(height: 8),
                            const Text(
                              'Not on Samatva yet? They get a placeholder member you can split with — the account links up when they sign up with the same email.',
                              style: TextStyle(
                                fontSize: 10,
                                height: 1.5,
                                color: AppColors.inkFaint,
                              ),
                            ),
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
                              label: 'Create circle',
                              icon: Icons.auto_awesome_rounded,
                              loading: _busy,
                              onPressed: _busy ? null : _create,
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
