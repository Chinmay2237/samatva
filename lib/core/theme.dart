import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Samatva's design tokens — the VS Code Dark+ palette.
///
/// Editor surfaces (#1E1E1E / #252526), #3C3C3C borders, #D4D4D4 text and
/// the signature #007ACC blue accent, with Dark+ syntax hues (green
/// #4EC9B0, red #F44747, keyword blue #569CD6…) used sparingly.
class AppColors {
  AppColors._();

  static const bg = Color(0xFF1E1E1E);
  static const bgLift = Color(0xFF252526);
  static const bgCard = Color(0xFF252526);

  static const ink = Color(0xFFD4D4D4);
  static const inkSoft = Color(0xFFB8BDC4);
  static const inkDim = Color(0xFF8E939C);
  static const inkFaint = Color(0xFF5F646B);

  /// Primary accent — VS Code blue.
  static const mint = Color(0xFF0098FF);
  static const mintDeep = Color(0xFF007ACC);
  static const iris = Color(0xFF569CD6);
  static const irisDeep = Color(0xFF2F6F9F);
  static const coral = Color(0xFFF44747);
  static const coralDeep = Color(0xFFD13438);
  static const amber = Color(0xFFD7BA7D);
  static const sky = Color(0xFF4EC9B0);
  static const violet = Color(0xFFC586C0);
  static const rose = Color(0xFFCE9178);
  static const lime = Color(0xFFB5CEA8);

  static const positive = Color(0xFF4EC9B0);
  static const negative = Color(0xFFF44747);

  static const glassBorder = Color(0xFF3C3C3C);
  static const glassTop = Color(0x14FFFFFF);
  static const glassBottom = Color(0x08FFFFFF);
  static const divider = Color(0xFF2E2E2E);

  static const brandGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [mint, mintDeep],
  );

  static const warmGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [amber, coral],
  );

  static const deepGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF252526), Color(0xFF1E1E1E)],
  );

  /// Muted Dark+ syntax pairs for avatars.
  static const avatarColors = <List<Color>>[
    [Color(0xFF0098FF), Color(0xFF005A9E)],
    [Color(0xFF4EC9B0), Color(0xFF1F7A68)],
    [Color(0xFF569CD6), Color(0xFF2F6F9F)],
    [Color(0xFFCE9178), Color(0xFF9A5F45)],
    [Color(0xFFB5CEA8), Color(0xFF6E8A5F)],
    [Color(0xFFC586C0), Color(0xFF8A4F86)],
    [Color(0xFF858585), Color(0xFF4A4A4A)],
    [Color(0xFFD7BA7D), Color(0xFF9A7F3F)],
  ];

  static List<Color> avatar(int index) =>
      avatarColors[index.clamp(0, avatarColors.length - 1)];

  /// Trip cover gradients: VS Code panel shades with a whisper of hue.
  /// Index 0–7 is stored by the backend.
  static const coverGradients = <List<Color>>[
    [Color(0xFF1B2A3A), Color(0xFF141C24)],
    [Color(0xFF14202B), Color(0xFF0F171D)],
    [Color(0xFF252526), Color(0xFF1B1B1C)],
    [Color(0xFF1E2420), Color(0xFF141815)],
    [Color(0xFF2A2118), Color(0xFF1B1610)],
    [Color(0xFF1A1E2A), Color(0xFF12141C)],
    [Color(0xFF23201F), Color(0xFF171515)],
    [Color(0xFF18242E), Color(0xFF10181F)],
  ];

  static const coverAccents = <Color>[
    mint,
    sky,
    rose,
    amber,
    iris,
    mint,
    violet,
    sky,
  ];

  /// Chart ramp in Dark+ tones: accent blue, editor text, grays, syntax hues.
  static const chartRamp = <Color>[
    mint,
    Color(0xFFD4D4D4),
    Color(0xFF858585),
    Color(0xFF569CD6),
    Color(0xFF4EC9B0),
    Color(0xFF6B6B6B),
    Color(0xFF3C3C3C),
    Color(0xFF2D2D2D),
  ];

  static List<Color> cover(int index) =>
      coverGradients[index.clamp(0, coverGradients.length - 1)];
  static Color coverAccent(int index) =>
      coverAccents[index.clamp(0, coverAccents.length - 1)];
}

class AppText {
  AppText._();

  static const display = TextStyle(
    fontFamily: 'Sora',
    fontWeight: FontWeight.w600,
    letterSpacing: -1.2,
    color: AppColors.ink,
  );

  static const number = TextStyle(
    fontFamily: 'Sora',
    fontWeight: FontWeight.w600,
    letterSpacing: -1.0,
    color: AppColors.ink,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  static const label = TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w700,
    letterSpacing: 1.4,
    color: AppColors.inkDim,
  );

  static const body = TextStyle(
    fontSize: 14.5,
    height: 1.45,
    color: AppColors.inkSoft,
  );
}

class AppTheme {
  AppTheme._();

  static ThemeData dark() {
    const scheme = ColorScheme(
      brightness: Brightness.dark,
      primary: AppColors.mint,
      onPrimary: Color(0xFFFFFFFF),
      secondary: AppColors.iris,
      onSecondary: Color(0xFFFFFFFF),
      surface: AppColors.bgCard,
      onSurface: AppColors.ink,
      error: AppColors.coral,
      onError: Color(0xFFFFFFFF),
      outline: AppColors.glassBorder,
      outlineVariant: AppColors.divider,
      surfaceContainerHighest: AppColors.bgLift,
    );

    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
      fontFamily: 'Manrope',
      scaffoldBackgroundColor: AppColors.bg,
      splashFactory: InkSparkle.splashFactory,
    );

    return base.copyWith(
      textTheme: base.textTheme
          .apply(fontFamily: 'Manrope', bodyColor: AppColors.ink)
          .copyWith(
            displayLarge: AppText.display.copyWith(fontSize: 44),
            displayMedium: AppText.display.copyWith(fontSize: 34),
            headlineLarge: AppText.display.copyWith(fontSize: 28),
            headlineMedium: AppText.display.copyWith(fontSize: 24),
            titleLarge: const TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.3,
              color: AppColors.ink,
            ),
            titleMedium: const TextStyle(
              fontSize: 15.5,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
            bodyLarge: const TextStyle(
              fontSize: 15.5,
              height: 1.45,
              color: AppColors.inkSoft,
            ),
            bodyMedium: const TextStyle(
              fontSize: 14,
              height: 1.45,
              color: AppColors.inkSoft,
            ),
            bodySmall: const TextStyle(
              fontSize: 12.5,
              height: 1.4,
              color: AppColors.inkDim,
            ),
            labelLarge: const TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        systemOverlayStyle: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.light,
          systemNavigationBarColor: AppColors.bgLift,
          systemNavigationBarIconBrightness: Brightness.light,
          systemNavigationBarDividerColor: AppColors.glassBorder,
        ),
        titleTextStyle: TextStyle(
          fontFamily: 'Sora',
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: AppColors.ink,
        ),
        iconTheme: IconThemeData(color: AppColors.ink, size: 22),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: const Color(0xFF252526),
        contentTextStyle: const TextStyle(color: AppColors.ink, fontSize: 14),
        behavior: SnackBarBehavior.floating,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: const BorderSide(color: AppColors.glassBorder),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: const Color(0xFF252526),
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: AppColors.glassBorder),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        modalBarrierColor: Color(0xB3000000),
      ),
      textSelectionTheme: const TextSelectionThemeData(
        cursorColor: AppColors.mint,
        selectionColor: Color(0x66264F78),
        selectionHandleColor: AppColors.mint,
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.divider,
        thickness: 1,
        space: 1,
      ),
      iconTheme: const IconThemeData(color: AppColors.inkSoft),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.mint,
          foregroundColor: const Color(0xFFFFFFFF),
          minimumSize: const Size(0, 52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: const Color(0xFF252526),
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: AppColors.glassBorder),
        ),
        headerForegroundColor: AppColors.ink,
        dayForegroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return Colors.white;
          if (states.contains(WidgetState.disabled)) return AppColors.inkFaint;
          return AppColors.ink;
        }),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.mint,
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.mint,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          textStyle: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? Colors.white : AppColors.inkDim,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected)
              ? AppColors.mintDeep
              : AppColors.glassBorder,
        ),
      ),
    );
  }
}

class Layout {
  Layout._();

  static const maxContent = 720.0;
  static const maxWide = 1060.0;

  static bool isWide(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= 880;

  static bool isCompact(BuildContext context) =>
      MediaQuery.sizeOf(context).width < 380;

  static EdgeInsets pagePadding(BuildContext context,
      {double base = 20, double max = 32}) {
    return EdgeInsets.symmetric(
      horizontal: (MediaQuery.sizeOf(context).width * 0.05).clamp(base, max),
    );
  }
}
