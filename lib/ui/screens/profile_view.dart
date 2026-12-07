import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app.dart';
import '../../core/api.dart';
import '../../core/theme.dart';
import '../sheets/server_sheet.dart';
import '../widgets/avatar.dart';
import '../widgets/buttons.dart';
import '../widgets/cards.dart';
import '../widgets/common.dart';
import '../widgets/fields.dart';
import '../widgets/glass.dart';
import '../widgets/logo.dart';
import '../widgets/motion.dart';

class ProfileView extends StatelessWidget {
  const ProfileView({super.key});

  Future<void> _logout(BuildContext context) async {
    final ok = await showGlassConfirm(
      context: context,
      title: 'Sign out?',
      message:
          'Your ledger stays on the server. Sign back in with your email and password.',
      confirmText: 'Sign out',
      destructive: true,
      icon: Icons.logout_rounded,
    );
    if (!ok || !context.mounted) return;
    await AppScope.read(context).logout();
  }

  Future<void> _editName(BuildContext context) async {
    final store = AppScope.read(context);
    final controller = TextEditingController(text: store.user?.name ?? '');
    final saved = await showGlassSheet<bool>(
      context: context,
      title: 'Your name',
      subtitle: 'This is what friends see on splits.',
      child: _NameForm(controller: controller),
    );
    controller.dispose();
    if (saved != true || !context.mounted) return;
    showSnack(context, 'Name updated');
  }

  Future<void> _editAvatar(BuildContext context) async {
    await showGlassSheet<void>(
      context: context,
      title: 'Avatar colour',
      subtitle: 'Pick a shade that feels like you.',
      child: const _AvatarPicker(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final user = store.user;
    final home = store.home;
    final pad = Layout.pagePadding(context);
    final isDemo = user?.email.toLowerCase() == 'aarav@demo.app';

    return ListView(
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
                const Reveal(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'YOU',
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.8,
                          color: AppColors.inkDim,
                        ),
                      ),
                      SizedBox(height: 3),
                      Text(
                        'Your corner',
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
                const SizedBox(height: 20),
                Reveal(
                  delay: const Duration(milliseconds: 60),
                  child: _ProfileHero(
                    name: user?.name ?? 'You',
                    email: user?.email ?? '',
                    avatarColor: user?.avatarColor ?? 0,
                    onAvatar: () => _editAvatar(context),
                    onEdit: () => _editName(context),
                  ),
                ),
                const SizedBox(height: 12),
                Reveal(
                  delay: const Duration(milliseconds: 120),
                  child: Row(
                    children: [
                      Expanded(
                        child: MetricTile(
                          label: 'Circles',
                          value: '${home?.groupCount ?? 0}',
                          icon: Icons.blur_circular_rounded,
                          color: AppColors.iris,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: MetricTile(
                          label: 'Logged',
                          value: '${home?.expensesAdded ?? 0}',
                          icon: Icons.receipt_long_rounded,
                          color: AppColors.mint,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: MetricTile(
                          label: 'Settlements',
                          value: '${home?.settlementsMade ?? 0}',
                          icon: Icons.handshake_rounded,
                          color: AppColors.amber,
                        ),
                      ),
                    ],
                  ),
                ),
                const SectionTitle(
                  title: 'Account',
                  padding: EdgeInsets.fromLTRB(0, 26, 0, 10),
                ),
                Reveal(
                  delay: const Duration(milliseconds: 180),
                  child: Glass(
                    radius: 22,
                    blur: 0,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 6,
                    ),
                    child: Column(
                      children: [
                        _AccountRow(
                          icon: Icons.badge_outlined,
                          color: AppColors.mint,
                          title: 'Display name',
                          value: user?.name ?? '—',
                          onTap: () => _editName(context),
                        ),
                        const GlassDivider(opacity: 0.05),
                        _AccountRow(
                          icon: Icons.palette_outlined,
                          color: AppColors.coral,
                          title: 'Avatar colour',
                          value: 'Shade ${(user?.avatarColor ?? 0) + 1}',
                          onTap: () => _editAvatar(context),
                        ),
                        const GlassDivider(opacity: 0.05),
                        _AccountRow(
                          icon: Icons.dns_outlined,
                          color: AppColors.sky,
                          title: 'Server',
                          value: store.api.hostLabel,
                          onTap: () => showServerSheet(
                            context,
                            current: store.api.baseUrl,
                          ),
                        ),
                        const GlassDivider(opacity: 0.05),
                        _AccountRow(
                          icon: Icons.alternate_email_rounded,
                          color: AppColors.iris,
                          title: 'Email',
                          value: user?.email ?? '—',
                          trailing: const Padding(
                            padding: EdgeInsets.only(right: 4),
                            child: Icon(
                              Icons.lock_outline_rounded,
                              size: 14,
                              color: AppColors.inkFaint,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (isDemo) ...[
                  const SizedBox(height: 12),
                  const Reveal(
                    delay: Duration(milliseconds: 220),
                    child: InfoBanner(
                      icon: Icons.local_fire_department_rounded,
                      color: AppColors.amber,
                      text:
                          'You are exploring the seeded demo. Feel free to add expenses and settle up — it is your own copy of the data.',
                    ),
                  ),
                ],
                const SectionTitle(
                  title: 'About',
                  padding: EdgeInsets.fromLTRB(0, 26, 0, 10),
                ),
                Reveal(
                  delay: const Duration(milliseconds: 250),
                  child: Glass(
                    radius: 22,
                    blur: 0,
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                    borderColor: AppColors.mint.withValues(alpha: 0.10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const SamatvaMark(size: 40),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const SamatvaWordmark(size: 19),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Version 1.0.0 · your own server',
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      color: AppColors.inkDim.withValues(
                                        alpha: 0.9,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        const Text(
                          'Samatva means balance. Every expense is split to the last paisa, every balance sums to zero, and the settlement plan uses the fewest possible transfers.',
                          style: TextStyle(
                            fontSize: 11.5,
                            height: 1.55,
                            color: AppColors.inkDim,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: const [
                            PillTag(
                              label: 'EQUAL SPLITS',
                              color: AppColors.mint,
                            ),
                            PillTag(
                              label: 'EXACT',
                              color: AppColors.iris,
                            ),
                            PillTag(
                              label: 'PERCENT',
                              color: AppColors.amber,
                            ),
                            PillTag(
                              label: 'SHARES',
                              color: AppColors.coral,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 26),
                Reveal(
                  delay: const Duration(milliseconds: 300),
                  child: SecondaryButton(
                    label: 'Sign out',
                    icon: Icons.logout_rounded,
                    accent: AppColors.coral,
                    onPressed: () => _logout(context),
                  ),
                ),
                const SizedBox(height: 18),
                Center(
                  child: GestureDetector(
                    onLongPress: () {
                      Clipboard.setData(
                        const ClipboardData(text: 'Samatva · 1.0.0'),
                      );
                      showSnack(context, 'Version copied');
                    },
                    child: const Text(
                      'MADE FOR SHARED MONEY · SAMATVA 1.0.0',
                      style: TextStyle(
                        fontSize: 8.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.5,
                        color: Color(0x555E6B80),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _ProfileHero extends StatelessWidget {
  const _ProfileHero({
    required this.name,
    required this.email,
    required this.avatarColor,
    required this.onAvatar,
    required this.onEdit,
  });

  final String name;
  final String email;
  final int avatarColor;
  final VoidCallback onAvatar;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    return GlassSheen(
      accent: AppColors.avatar(avatarColor).first,
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
      child: Row(
        children: [
          ScaleTap(
            onTap: onAvatar,
            scale: 0.94,
            child: Avatar(
              name: name,
              colorIndex: avatarColor,
              size: 70,
              ring: true,
            ),
          ),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: 'Sora',
                          fontSize: 21,
                          fontWeight: FontWeight.w600,
                          letterSpacing: -0.6,
                          color: AppColors.ink,
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    ScaleTap(
                      onTap: onEdit,
                      haptics: false,
                      child: const Padding(
                        padding: EdgeInsets.all(4),
                        child: Icon(
                          Icons.edit_outlined,
                          size: 15,
                          color: AppColors.inkDim,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  email,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.inkDim,
                  ),
                ),
                const SizedBox(height: 9),
                Row(
                  children: [
                    const PillTag(
                      label: 'SIGNED IN',
                      color: AppColors.mint,
                      icon: Icons.verified_rounded,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Tap the avatar to recolour',
                      style: TextStyle(
                        fontSize: 9.5,
                        color: AppColors.inkFaint.withValues(alpha: 0.9),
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

class _AccountRow extends StatelessWidget {
  const _AccountRow({
    required this.icon,
    required this.color,
    required this.title,
    required this.value,
    this.onTap,
    this.trailing,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String value;
  final VoidCallback? onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return ScaleTap(
      onTap: onTap,
      haptics: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 12, 8, 12),
        child: Row(
          children: [
            SoftIconBadge(icon: icon, color: color, size: 36),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 10.5,
                      color: AppColors.inkDim,
                    ),
                  ),
                ],
              ),
            ),
            ?trailing,
            if (onTap != null)
              const Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: AppColors.inkFaint,
              ),
          ],
        ),
      ),
    );
  }
}

class _NameForm extends StatefulWidget {
  const _NameForm({required this.controller});

  final TextEditingController controller;

  @override
  State<_NameForm> createState() => _NameFormState();
}

class _NameFormState extends State<_NameForm> {
  bool _busy = false;
  String? _error;

  Future<void> _save() async {
    final name = widget.controller.text.trim();
    if (name.length < 2) {
      setState(() => _error = 'Names need at least two characters.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await AppScope.read(context).updateProfile(name: name);
      if (mounted) Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Could not save that name.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GlassField(
          controller: widget.controller,
          hint: 'Your name',
          icon: Icons.person_outline_rounded,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.done,
          autofocus: true,
          enabled: !_busy,
          onSubmitted: (_) => _save(),
        ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(
              _error!,
              style: const TextStyle(
                fontSize: 11.5,
                color: AppColors.coral,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        const SizedBox(height: 16),
        PrimaryButton(
          label: 'Save name',
          loading: _busy,
          height: 50,
          onPressed: _busy ? null : _save,
        ),
      ],
    );
  }
}

class _AvatarPicker extends StatefulWidget {
  const _AvatarPicker();

  @override
  State<_AvatarPicker> createState() => _AvatarPickerState();
}

class _AvatarPickerState extends State<_AvatarPicker> {
  late int _selected;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _selected = AppScope.read(context).user?.avatarColor ?? 0;
  }

  Future<void> _save() async {
    setState(() => _busy = true);
    try {
      await AppScope.read(context).updateProfile(avatarColor: _selected);
      if (!mounted) return;
      showSnack(context, 'Avatar recoloured');
      Navigator.of(context).pop();
    } catch (_) {
      if (mounted) {
        setState(() => _busy = false);
        showSnack(context, 'Could not change the colour.', error: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            for (var i = 0; i < AppColors.avatarColors.length; i++)
              ScaleTap(
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _selected = i);
                },
                haptics: false,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: _selected == i
                          ? AppColors.ink
                          : Colors.transparent,
                      width: 1.6,
                    ),
                  ),
                  child: Avatar(
                    name: AppScope.read(context).user?.name ?? 'You',
                    colorIndex: i,
                    size: 48,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 20),
        PrimaryButton(
          label: 'Use this shade',
          loading: _busy,
          height: 50,
          onPressed: _busy ? null : _save,
        ),
      ],
    );
  }
}
