import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:samatva/app.dart';
import 'package:samatva/core/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'localEmail': 'aarav@demo.app',
      'localPass': 'demo1234',
    });
  });

  testWidgets('app boots into the splash stage', (tester) async {
    await tester.pumpWidget(const SamatvaApp());
    await tester.pump();

    expect(find.byType(MaterialApp), findsOneWidget);
    expect(find.text('Samatva'), findsOneWidget);
  });

  testWidgets('splash gives way to the shell — no sign-in screen',
      (tester) async {
    await tester.pumpWidget(const SamatvaApp());
    // Boot runs in the background (local session attempt against the mock
    // HTTP client fails fast); pump until the shell nav appears.
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 200));
      if (find.text('Circles').evaluate().isNotEmpty) break;
    }

    expect(find.text('Circles'), findsWidgets);
    expect(find.text('Sign in'), findsNothing);
  });

  testWidgets('theme exposes the midnight canvas', (tester) async {
    final theme = AppTheme.dark();
    expect(theme.scaffoldBackgroundColor, AppColors.bg);
    expect(theme.colorScheme.brightness, Brightness.dark);
  });
}
