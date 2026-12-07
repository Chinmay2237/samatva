import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:samatva/app.dart';
import 'package:samatva/core/models.dart';
import 'package:samatva/core/store.dart';
import 'package:samatva/core/theme.dart';
import 'package:samatva/ui/screens/add_expense_screen.dart';
import 'package:samatva/ui/screens/group_screen.dart';
import 'package:samatva/ui/screens/settle_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// End-to-end smoke test driven against a local backend.
/// Skips itself when no backend answers on [_api], so `flutter test`
/// stays green on machines without one.
const _api = 'http://127.0.0.1:8787';

Future<bool> _backendUp(WidgetTester tester) async {
  var up = false;
  await tester.runAsync(() async {
    final client = HttpClient();
    try {
      final request = await client
          .getUrl(Uri.parse('$_api/api/health'))
          .timeout(const Duration(seconds: 2));
      final response = await request.close().timeout(
        const Duration(seconds: 2),
      );
      up = response.statusCode == 200;
      await response.drain<void>().timeout(const Duration(seconds: 2));
    } catch (_) {
      up = false;
    } finally {
      client.close(force: true);
    }
  });
  return up;
}

Future<AppStore> _signedInStore(WidgetTester tester) async {
  SharedPreferences.setMockInitialValues(<String, Object>{'baseUrl': _api});
  final store = AppStore();
  store.api.baseUrl = _api;
  await tester.runAsync(() async {
    await store.login('aarav@demo.app', 'demo1234');
  });
  return store;
}

Future<GroupDetail> _fetchGroup(WidgetTester tester, AppStore store) async {
  late GroupDetail detail;
  await tester.runAsync(() async {
    detail = await store.fetchGroup('g_goa');
  });
  return detail;
}

Widget _wrap(AppStore store, Widget home) {
  return AppScope(
    store: store,
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark(),
      home: home,
    ),
  );
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 20; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 150)),
    );
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  setUpAll(() {
    HttpOverrides.global = null;
  });

  for (final size in const [Size(320, 640), Size(411, 891)]) {
    testWidgets('login and screens fit ${size.width.toInt()}px',
        (tester) async {
      if (!await _backendUp(tester)) {
        markTestSkipped('Samatva backend not running at $_api');
        return;
      }
      tester.view.physicalSize = size * 3;
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues(<String, Object>{'baseUrl': _api});

      await tester.pumpWidget(const SamatvaApp());
      await tester.pump(const Duration(milliseconds: 1300));
      await tester.pump(const Duration(milliseconds: 800));
      expect(find.byType(TextField), findsNWidgets(2));
      await tester.enterText(find.byType(TextField).at(0), 'aarav@demo.app');
      await tester.enterText(find.byType(TextField).at(1), 'demo1234');
      await tester.testTextInput.receiveAction(TextInputAction.done);

      for (var i = 0; i < 40; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 150)),
        );
        await tester.pump(const Duration(milliseconds: 100));
        if (find.textContaining('Goa Trip').evaluate().isNotEmpty) break;
      }
      expect(find.textContaining('Goa Trip'), findsWidgets);
      await tester.pump(const Duration(milliseconds: 800));

      // Leave the shell cleanly before swapping to standalone screens.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();

      final store = await _signedInStore(tester);
      final detail = await _fetchGroup(tester, store);

      await tester.pumpWidget(_wrap(store, GroupScreen(groupId: 'g_goa')));
      await _settle(tester);
      expect(find.text('Balances'), findsWidgets);
      await tester.tap(find.text('Balances').first, warnIfMissed: false);
      await tester.pump(const Duration(milliseconds: 600));
      await tester.tap(find.text('Insights').first, warnIfMissed: false);
      await tester.pump(const Duration(milliseconds: 600));

      await tester.pumpWidget(_wrap(store, AddExpenseScreen(detail: detail)));
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('New expense'), findsWidgets);
      for (final mode in ['Exact', '%', 'Shares', 'Equally']) {
        await tester.tap(find.text(mode).first, warnIfMissed: false);
        await tester.pump(const Duration(milliseconds: 400));
      }

      await tester.pumpWidget(_wrap(store, SettleScreen(detail: detail)));
      await tester.pump(const Duration(milliseconds: 600));

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      // Idle HTTP keep-alive timers from the loopback calls would otherwise
      // outlive the test; let fake time swallow them.
      await tester.pump(const Duration(seconds: 20));
      store.dispose();
    });
  }
}
