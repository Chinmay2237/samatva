import 'package:flutter/material.dart';

import '../../app.dart';
import '../../core/api.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../widgets/buttons.dart';
import '../widgets/common.dart';
import '../widgets/fields.dart';
import '../widgets/motion.dart';

Future<void> showServerSheet(
  BuildContext context, {
  String? current,
}) {
  return showGlassSheet<void>(
    context: context,
    title: 'Server',
    subtitle: 'Where Samatva keeps its ledger',
    child: _ServerForm(initial: current),
  );
}

class _ServerForm extends StatefulWidget {
  const _ServerForm({this.initial});

  final String? initial;

  @override
  State<_ServerForm> createState() => _ServerFormState();
}

class _ServerFormState extends State<_ServerForm> {
  late final AppStore _store = AppScope.read(context);
  late final TextEditingController _url = TextEditingController(
    text: widget.initial ?? _store.api.baseUrl,
  );
  bool _busy = false;
  String? _error;

  static const _presets = <String>[
    'http://127.0.0.1:8787',
    'http://localhost:8787',
    'http://10.0.2.2:8787',
  ];

  @override
  void dispose() {
    _url.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await _store.changeServer(_url.text);
      if (!mounted) return;
      showSnack(context, 'Connected to ${_store.api.hostLabel}');
      Navigator.of(context).pop();
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'That address did not answer.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _use(String value) {
    setState(() {
      _url.text = value;
      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GlassField(
          controller: _url,
          label: 'Base URL',
          hint: 'http://192.168.1.4:8787',
          icon: Icons.dns_rounded,
          keyboardType: TextInputType.url,
          textInputAction: TextInputAction.done,
          enabled: !_busy,
          autofillHints: const [],
          onSubmitted: (_) => _save(),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final preset in _presets)
              ScaleTap(
                onTap: _busy ? null : () => _use(preset),
                haptics: false,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(9),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.08),
                    ),
                  ),
                  child: Text(
                    preset.replaceFirst('http://', ''),
                    style: const TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.inkDim,
                    ),
                  ),
                ),
              ),
          ],
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 200),
          child: _error == null
              ? const SizedBox(height: 16)
              : Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(
                    _error!,
                    style: const TextStyle(
                      fontSize: 12,
                      height: 1.4,
                      color: AppColors.coral,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
        ),
        const SizedBox(height: 4),
        PrimaryButton(
          label: 'Test & save',
          icon: Icons.wifi_tethering_rounded,
          loading: _busy,
          height: 50,
          onPressed: _busy ? null : _save,
        ),
        const SizedBox(height: 16),
        const _ServerNote(
          icon: Icons.phone_iphone_rounded,
          text:
              'On a phone, point this at your computer’s LAN address (192.168.x.x) — the phone and laptop must share Wi-Fi.',
        ),
        const SizedBox(height: 10),
        const _ServerNote(
          icon: Icons.memory_rounded,
          text:
              'Android emulator: use 10.0.2.2. Web and desktop: 127.0.0.1 works.',
        ),
      ],
    );
  }
}

class _ServerNote extends StatelessWidget {
  const _ServerNote({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 14, color: AppColors.inkFaint),
        const SizedBox(width: 9),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 11,
              height: 1.5,
              color: AppColors.inkFaint,
            ),
          ),
        ),
      ],
    );
  }
}
