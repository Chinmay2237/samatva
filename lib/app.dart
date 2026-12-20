import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'core/store.dart';
import 'core/theme.dart';
import 'ui/screens/name_gate_screen.dart';
import 'ui/screens/shell_screen.dart';
import 'ui/screens/splash_screen.dart';

/// Exposes the single [AppStore] to the widget tree.
class AppScope extends InheritedNotifier<AppStore> {
  const AppScope({
    super.key,
    required AppStore store,
    required super.child,
  }) : super(notifier: store);

  /// Rebuilds the caller whenever the store changes.
  static AppStore of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope is missing above this widget.');
    return scope!.notifier!;
  }

  /// Reads the store without subscribing to changes.
  static AppStore read(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope is missing above this widget.');
    return scope!.notifier!;
  }
}

class SamatvaApp extends StatefulWidget {
  const SamatvaApp({super.key});

  @override
  State<SamatvaApp> createState() => _SamatvaAppState();
}

class _SamatvaAppState extends State<SamatvaApp> {
  late final AppStore _store = AppStore();

  @override
  void initState() {
    super.initState();
    _store.boot();
  }

  @override
  void dispose() {
    _store.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      store: _store,
      child: MaterialApp(
        title: 'Samatva',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark(),
        darkTheme: AppTheme.dark(),
        themeMode: ThemeMode.dark,
        home: const RootGate(),
        builder: (context, child) {
          final media = MediaQuery.of(context);
          return MediaQuery(
            data: media.copyWith(
              textScaler: media.textScaler.clamp(
                minScaleFactor: 0.9,
                maxScaleFactor: 1.32,
              ),
            ),
            child: child ?? const SizedBox.shrink(),
          );
        },
      ),
    );
  }
}

/// Decides between splash, auth and the signed-in shell.
class RootGate extends StatefulWidget {
  const RootGate({super.key});

  @override
  State<RootGate> createState() => _RootGateState();
}

class _RootGateState extends State<RootGate> {
  static const _minimumSplash = Duration(milliseconds: 1100);

  Timer? _timer;
  bool _minElapsed = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer(_minimumSplash, () {
      if (mounted) setState(() => _minElapsed = true);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final stillSplashing = store.booting || !_minElapsed;

    final reduced =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    final Widget child;
    final String stage;
    if (stillSplashing) {
      stage = 'splash';
      child = const SplashScreen();
    } else if (store.needsName) {
      // Very first launch on this device: pick a display name once.
      stage = 'welcome';
      child = const NameGateScreen();
    } else {
      // Returning device: boot() already restored (or created) the local
      // session silently, so the shell is always the destination.
      stage = 'shell';
      child = const ShellScreen();
    }

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: AppColors.bgLift,
        systemNavigationBarIconBrightness: Brightness.light,
        systemNavigationBarDividerColor: AppColors.glassBorder,
      ),
      child: AnimatedSwitcher(
        duration: reduced ? Duration.zero : const Duration(milliseconds: 650),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        transitionBuilder: (child, animation) {
          return FadeTransition(
            opacity: animation,
            child: ScaleTransition(
              scale: Tween<double>(begin: 1.02, end: 1).animate(animation),
              child: child,
            ),
          );
        },
        child: KeyedSubtree(key: ValueKey(stage), child: child),
      ),
    );
  }
}
