import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app.dart';
import '../../core/api.dart';
import '../../core/models.dart';
import '../../core/theme.dart';
import '../nav.dart';
import '../widgets/aurora_background.dart';
import '../widgets/buttons.dart';
import '../widgets/glass.dart';
import '../widgets/motion.dart';
import 'group_screen.dart';

Future<GroupDetail?> openJoinGroup(BuildContext context) async {
  final joined = await pushScreen<GroupDetail>(
    context,
    const JoinGroupScreen(),
  );
  if (joined != null && context.mounted) {
    await openGroup(context, joined);
  }
  return joined;
}

class JoinGroupScreen extends StatefulWidget {
  const JoinGroupScreen({super.key});

  @override
  State<JoinGroupScreen> createState() => _JoinGroupScreenState();
}

class _JoinGroupScreenState extends State<JoinGroupScreen> {
  final _code = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _join() async {
    FocusScope.of(context).unfocus();
    final code = _code.text.trim().toUpperCase();
    if (code.length < 4) {
      setState(() => _error = 'Invite codes are at least four characters.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final detail = await AppScope.read(context).joinGroup(code);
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
        _error = 'Could not join that circle.';
        _busy = false;
      });
    }
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text?.trim();
    if (text == null || text.isEmpty) return;
    setState(() {
      _code.text = text.toUpperCase();
      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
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
                      child: Text(
                        'Join a circle',
                        style: TextStyle(
                          fontFamily: 'Sora',
                          fontSize: 19,
                          fontWeight: FontWeight.w600,
                          letterSpacing: -0.5,
                          color: AppColors.ink,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  physics: const BouncingScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(
                    22,
                    30,
                    22,
                    30 + MediaQuery.viewInsetsOf(context).bottom * 0.2,
                  ),
                  children: [
                    Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 460),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Reveal(
                              child: Icon(
                                Icons.link_rounded,
                                size: 46,
                                color: AppColors.mint,
                              ),
                            ),
                            const SizedBox(height: 18),
                            const Reveal(
                              delay: Duration(milliseconds: 60),
                              child: Text(
                                'One code,\nsame ledger.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontFamily: 'Sora',
                                  fontSize: 30,
                                  height: 1.15,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: -1.2,
                                  color: AppColors.ink,
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            const Reveal(
                              delay: Duration(milliseconds: 100),
                              child: Text(
                                'Ask a friend for the six-character code under their circle name. Everything you both log stays in sync.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  height: 1.55,
                                  color: AppColors.inkDim,
                                ),
                              ),
                            ),
                            const SizedBox(height: 26),
                            Reveal(
                              delay: const Duration(milliseconds: 140),
                              child: Glass(
                                radius: 26,
                                blur: 22,
                                padding: const EdgeInsets.fromLTRB(
                                  20,
                                  22,
                                  20,
                                  20,
                                ),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    TextField(
                                      controller: _code,
                                      autofocus: true,
                                      textAlign: TextAlign.center,
                                      textCapitalization:
                                          TextCapitalization.characters,
                                      textInputAction: TextInputAction.done,
                                      onSubmitted: (_) => _join(),
                                      onTapOutside: (_) =>
                                          FocusScope.of(context).unfocus(),
                                      inputFormatters: [
                                        FilteringTextInputFormatter.allow(
                                          RegExp(r'[a-zA-Z0-9]'),
                                        ),
                                        LengthLimitingTextInputFormatter(12),
                                        _UpperCaseFormatter(),
                                      ],
                                      style: const TextStyle(
                                        fontFamily: 'Sora',
                                        fontSize: 30,
                                        fontWeight: FontWeight.w600,
                                        letterSpacing: 8,
                                        color: AppColors.ink,
                                      ),
                                      cursorColor: AppColors.mint,
                                      decoration: const InputDecoration(
                                        hintText: 'GOA26X',
                                        hintStyle: TextStyle(
                                          fontFamily: 'Sora',
                                          fontSize: 28,
                                          letterSpacing: 8,
                                          color: Color(0x335E6B80),
                                        ),
                                        border: InputBorder.none,
                                        isDense: true,
                                        contentPadding:
                                            EdgeInsets.symmetric(vertical: 6),
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    const Center(
                                      child: Text(
                                        'HEROES OF THE LEDGER',
                                        style: TextStyle(
                                          fontSize: 8.5,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: 2,
                                          color: AppColors.inkFaint,
                                        ),
                                      ),
                                    ),
                                    if (_error != null) ...[
                                      const SizedBox(height: 14),
                                      Text(
                                        _error!,
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(
                                          fontSize: 11.5,
                                          height: 1.4,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.coral,
                                        ),
                                      ),
                                    ],
                                    const SizedBox(height: 20),
                                    PrimaryButton(
                                      label: 'Join circle',
                                      icon: Icons.login_rounded,
                                      loading: _busy,
                                      onPressed: _busy ? null : _join,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 14),
                            Row(
                              children: [
                                Expanded(
                                  child: SecondaryButton(
                                    label: 'Paste code',
                                    icon: Icons.content_paste_rounded,
                                    height: 46,
                                    onPressed: _busy ? null : _paste,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: SecondaryButton(
                                    label: 'Try GOA26X',
                                    icon: Icons.local_fire_department_rounded,
                                    height: 46,
                                    accent: AppColors.amber,
                                    onPressed: _busy
                                        ? null
                                        : () => setState(() {
                                              _code.text = 'GOA26X';
                                              _error = null;
                                            }),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 22),
                            const Text(
                              'The demo seed ships with GOA26X (Goa Trip ’26), FLAT4B (Flat 4B) and BRNCH7 (Sunday Brunch Club).',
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

class _UpperCaseFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    return newValue.copyWith(text: newValue.text.toUpperCase());
  }
}
