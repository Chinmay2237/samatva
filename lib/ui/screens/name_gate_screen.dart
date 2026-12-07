import 'package:flutter/material.dart';

import '../../app.dart';
import '../../core/api.dart';
import '../../core/theme.dart';
import '../sheets/server_sheet.dart';
import '../widgets/aurora_background.dart';
import '../widgets/buttons.dart';
import '../widgets/fields.dart';
import '../widgets/glass.dart';
import '../widgets/logo.dart';
import '../widgets/motion.dart';

/// First-launch only: ask for a display name — no email, no password.
/// The store registers a generated local identity behind the scenes and
/// remembers it on-device, so this screen appears exactly once.
class NameGateScreen extends StatefulWidget {
  const NameGateScreen({super.key});

  @override
  State<NameGateScreen> createState() => _NameGateScreenState();
}

class _NameGateScreenState extends State<NameGateScreen> {
  final _controller = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final name = _controller.text.trim();
    if (name.length < 2) {
      setState(() => _error = 'Tell us your name (2+ characters).');
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await AppScope.read(context).createIdentity(name);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) {
        setState(
          () => _error =
              'Could not reach the server. Check the server address below.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    return Scaffold(
      backgroundColor: AppColors.bg,
      resizeToAvoidBottomInset: true,
      body: AuroraBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(22, 40, 22, 28),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Reveal(
                      child: Row(
                        children: [
                          SamatvaMark(size: 46),
                          SizedBox(width: 14),
                          SamatvaWordmark(size: 26),
                        ],
                      ),
                    ),
                    const SizedBox(height: 38),
                    const Reveal(
                      delay: Duration(milliseconds: 60),
                      child: Text(
                        'What should\nfriends call you?',
                        style: TextStyle(
                          fontFamily: 'Sora',
                          fontSize: 32,
                          fontWeight: FontWeight.w600,
                          letterSpacing: -1.2,
                          height: 1.08,
                          color: AppColors.ink,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Reveal(
                      delay: Duration(milliseconds: 120),
                      child: Text(
                        'Just your name — no password, no sign-up forms. '
                        'It shows on every split you join, and this phone '
                        'remembers you from now on.',
                        style: TextStyle(
                          fontSize: 13,
                          height: 1.55,
                          color: AppColors.inkDim,
                        ),
                      ),
                    ),
                    const SizedBox(height: 26),
                    Reveal(
                      delay: const Duration(milliseconds: 180),
                      child: Glass(
                        radius: 24,
                        blur: 22,
                        padding: const EdgeInsets.fromLTRB(20, 18, 20, 22),
                        borderColor: AppColors.glassBorder,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            GlassField(
                              controller: _controller,
                              hint: 'Your name',
                              icon: Icons.person_outline_rounded,
                              autofocus: true,
                              textInputAction: TextInputAction.done,
                              textCapitalization: TextCapitalization.words,
                              autofillHints: const [AutofillHints.name],
                              enabled: !_busy,
                              onSubmitted: (_) => _submit(),
                            ),
                            if (_error != null) ...[
                              const SizedBox(height: 12),
                              Text(
                                _error!,
                                style: const TextStyle(
                                  fontSize: 12,
                                  height: 1.45,
                                  color: AppColors.coral,
                                ),
                              ),
                            ],
                            const SizedBox(height: 16),
                            PrimaryButton(
                              label: 'Start splitting',
                              icon: Icons.arrow_forward_rounded,
                              loading: _busy,
                              onPressed: _busy ? null : _submit,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 26),
                    Reveal(
                      delay: const Duration(milliseconds: 260),
                      child: Center(
                        child: ScaleTap(
                          haptics: false,
                          onTap: () => showServerSheet(context),
                          child: Glass(
                            radius: 14,
                            blur: 0,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 9,
                            ),
                            borderColor: AppColors.glassBorder,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 6,
                                  height: 6,
                                  decoration: const BoxDecoration(
                                    color: AppColors.mint,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    'Server · ${store.api.hostLabel}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.inkDim,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                const Icon(
                                  Icons.tune_rounded,
                                  size: 13,
                                  color: AppColors.inkFaint,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
