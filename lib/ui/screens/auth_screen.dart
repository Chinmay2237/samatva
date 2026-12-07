import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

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

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _emailFocus = FocusNode();
  final _passwordFocus = FocusNode();

  bool _signUp = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  void _switchMode(bool signUp) {
    if (_busy) return;
    HapticFeedback.selectionClick();
    setState(() {
      _signUp = signUp;
      _error = null;
    });
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    final store = AppScope.read(context);
    final name = _name.text.trim();
    final email = _email.text.trim();
    final password = _password.text;

    final problem = _signUp
        ? (name.length < 2
            ? 'Please tell us your name.'
            : !email.contains('@')
                ? 'That email address looks off.'
                : password.length < 6
                    ? 'Use at least 6 characters for your password.'
                    : null)
        : (!email.contains('@')
            ? 'Enter the email you signed up with.'
            : password.isEmpty
                ? 'Enter your password.'
                : null);
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (_signUp) {
        await store.register(name, email, password);
      } else {
        await store.login(email, password);
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Could not reach Samatva. Try again.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _demo() async {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await AppScope.read(context).demoLogin();
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'The demo needs the Samatva server running.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _fillDemo() {
    setState(() {
      _signUp = false;
      _email.text = 'aarav@demo.app';
      _password.text = 'demo1234';
      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final store = AppScope.of(context);
    final compact = media.size.height < 720;

    return Scaffold(
      backgroundColor: AppColors.bg,
      resizeToAvoidBottomInset: true,
      body: AuroraBackground(
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  22,
                  compact ? 22 : 40,
                  22,
                  28 + media.viewInsets.bottom * 0.2,
                ),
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
                        SizedBox(height: compact ? 26 : 38),
                        const Reveal(
                          delay: Duration(milliseconds: 60),
                          child: _AuthHeadline(),
                        ),
                        SizedBox(height: compact ? 20 : 28),
                        Reveal(
                          delay: const Duration(milliseconds: 140),
                          child: _buildCard(context),
                        ),
                        const SizedBox(height: 18),
                        Reveal(
                          delay: const Duration(milliseconds: 260),
                          child: _DemoRow(
                            onDemo: _busy ? null : _demo,
                            onFill: _busy ? null : _fillDemo,
                          ),
                        ),
                        const SizedBox(height: 26),
                        Reveal(
                          delay: const Duration(milliseconds: 340),
                          child: _buildFooter(context, store.api.hostLabel),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildCard(BuildContext context) {
    return Glass(
      radius: 28,
      blur: 22,
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 22),
      borderColor: Colors.white.withValues(alpha: 0.11),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SegmentedGlass<bool>(
            options: const [
              SegmentOption(value: false, label: 'Sign in'),
              SegmentOption(value: true, label: 'Create account'),
            ],
            selected: _signUp,
            onChanged: _switchMode,
            height: 46,
          ),
          const SizedBox(height: 20),
          AnimatedSize(
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_signUp) ...[
                  GlassField(
                    controller: _name,
                    hint: 'Your name',
                    icon: Icons.person_outline_rounded,
                    textInputAction: TextInputAction.next,
                    textCapitalization: TextCapitalization.words,
                    autofillHints: const [AutofillHints.name],
                    enabled: !_busy,
                    onSubmitted: (_) => _emailFocus.requestFocus(),
                  ),
                  const SizedBox(height: 12),
                ],
                GlassField(
                  controller: _email,
                  hint: 'Email',
                  icon: Icons.alternate_email_rounded,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.email],
                  enabled: !_busy,
                  focusNode: _emailFocus,
                  onSubmitted: (_) => _passwordFocus.requestFocus(),
                ),
                const SizedBox(height: 12),
                GlassField(
                  controller: _password,
                  hint: _signUp ? 'Choose a password' : 'Password',
                  icon: Icons.lock_outline_rounded,
                  obscure: true,
                  textInputAction: TextInputAction.done,
                  autofillHints: [
                    _signUp ? AutofillHints.newPassword : AutofillHints.password,
                  ],
                  enabled: !_busy,
                  focusNode: _passwordFocus,
                  onSubmitted: (_) => _submit(),
                ),
              ],
            ),
          ),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            child: _error == null
                ? const SizedBox(height: 18)
                : Padding(
                    key: ValueKey(_error),
                    padding: const EdgeInsets.only(top: 14),
                    child: _ErrorBanner(message: _error!),
                  ),
          ),
          PrimaryButton(
            label: _signUp ? 'Create my account' : 'Sign in',
            icon: _signUp
                ? Icons.auto_awesome_rounded
                : Icons.arrow_forward_rounded,
            loading: _busy,
            onPressed: _busy ? null : _submit,
          ),
          if (_signUp) ...[
            const SizedBox(height: 12),
            const Text(
              'By continuing you agree to keep your friends’ splits honest.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11,
                height: 1.4,
                color: AppColors.inkFaint,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildFooter(BuildContext context, String host) {
    return Column(
      children: [
        ScaleTap(
          haptics: false,
          onTap: () => showServerSheet(context),
          child: Glass(
            radius: 14,
            blur: 0,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            borderColor: Colors.white.withValues(alpha: 0.07),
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
                    'Server · $host',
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
        const SizedBox(height: 14),
        const Text(
          'A private ledger for trips, flats and everything shared.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 10.5,
            height: 1.5,
            color: Color(0x665E6B80),
          ),
        ),
      ],
    );
  }
}

class _AuthHeadline extends StatelessWidget {
  const _AuthHeadline();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ShaderMask(
          shaderCallback: (rect) => AppColors.brandGradient.createShader(rect),
          child: const Text(
            'Shared money,\nin balance.',
            style: TextStyle(
              fontFamily: 'Sora',
              fontSize: 33,
              height: 1.12,
              fontWeight: FontWeight.w600,
              letterSpacing: -1.4,
              color: Colors.white,
            ),
          ),
        ),
        const SizedBox(height: 10),
        const Text(
          'Log the chai, the cab, the villa. Samatva keeps the ledger clean and settles everyone fairly.',
          style: TextStyle(
            fontSize: 13.5,
            height: 1.55,
            color: AppColors.inkDim,
          ),
        ),
      ],
    );
  }
}

class _DemoRow extends StatelessWidget {
  const _DemoRow({this.onDemo, this.onFill});

  final VoidCallback? onDemo;
  final VoidCallback? onFill;

  @override
  Widget build(BuildContext context) {
    return Glass(
      radius: 18,
      blur: 0,
      padding: const EdgeInsets.fromLTRB(16, 13, 12, 13),
      borderColor: AppColors.amber.withValues(alpha: 0.14),
      tint: AppColors.amber,
      child: Row(
        children: [
          const Icon(
            Icons.local_fire_department_rounded,
            size: 19,
            color: AppColors.amber,
          ),
          const SizedBox(width: 11),
          Expanded(
            child: ScaleTap(
              onTap: onFill,
              haptics: false,
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Peek inside the demo trip',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Goa ’26 · 5 friends · real balances',
                    style: TextStyle(
                      fontSize: 11,
                      color: AppColors.inkDim,
                    ),
                  ),
                ],
              ),
            ),
          ),
          ScaleTap(
            onTap: onDemo,
            scale: 0.94,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
              decoration: BoxDecoration(
                color: AppColors.amber.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(11),
                border: Border.all(
                  color: AppColors.amber.withValues(alpha: 0.22),
                ),
              ),
              child: const Text(
                'Try it',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: AppColors.amber,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.coral.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.coral.withValues(alpha: 0.22)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.error_outline_rounded,
            size: 16,
            color: AppColors.coral,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                fontSize: 12,
                height: 1.4,
                fontWeight: FontWeight.w600,
                color: AppColors.coral,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
