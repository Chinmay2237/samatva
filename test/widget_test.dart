import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:samatva/app.dart';
import 'package:samatva/core/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  testWidgets('app boots into the splash stage', (tester) async {
    await tester.pumpWidget(const SamatvaApp());
    await tester.pump();

    expect(find.byType(MaterialApp), findsOneWidget);
    expect(find.text('Samatva'), findsOneWidget);
  });

  testWidgets('splash gives way to the auth screen when signed out',
      (tester) async {
    await tester.pumpWidget(const SamatvaApp());
    await tester.pump(const Duration(milliseconds: 1300));
    await tester.pump(const Duration(milliseconds: 700));

    expect(find.text('Sign in'), findsWidgets);
  });

  testWidgets('theme exposes the midnight canvas', (tester) async {
    final theme = AppTheme.dark();
    expect(theme.scaffoldBackgroundColor, AppColors.bg);
    expect(theme.colorScheme.brightness, Brightness.dark);
  });
}
