import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Samatva's design tokens.
///
/// Deliberately minimal: a near-black neutral canvas, a single mint accent,
/// and a ramp of grays. Legacy accent names ([iris], [coral], ...) now map
/// to neutral tones so older call sites stay calm by default.
class AppColors {
  AppColors._();

  static const bg = Color(0xFF070808);
  static const bgLift = Color(0xFF0D1012);
  static const bgCard = Color(0xFF14171A);

  static const ink = Color(0xFFF4F6F8);
  static const inkSoft = Color(0xFFC3CAD2);
  static const inkDim = Color(0xFF8B94A0);
  static const inkFaint = Color(0xFF5B636E);

  /// The one accent.
  static const mint = Color(0xFF35D6B0);
  static const mintDeep = Color(0xFF0E9E7E);
  static const iris = Color(0xFF8B99AD);
  static const irisDeep = Color(0xFF626F84);
  static const coral = Color(0xFFE9EBEE);
  static const coralDeep = Color(0xFFC6CBD2);
  static const amber = Color(0xFFB7BFC9);
  static const sky = Color(0xFF7E8CA0);
  static const violet = Color(0xFF97A3B5);
  static const rose = Color(0xFFA3AEBD);
  static const lime = Color(0xFF6E7B8C);

  static const positive = mint;
  static const negative = coral;

  static const glassBorder = Color(0x1FFFFFFF);
  static const glassTop = Color(0x1AFFFFFF);
  static const glassBottom = Color(0x0AFFFFFF);
  static const divider = Color(0x14FFFFFF);

  static const brandGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [mint, Color(0xFF2BB894), mintDeep],
  );

  static const warmGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [amber, coral],
  );

  static const deepGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF0C0F11), Color(0xFF070808)],
  );

  /// Muted tonal pairs for avatars — same-family neutrals, low saturation.
  static const avatarColors = <List<Color>>[
    [Color(0xFF2FBFA0), Color(0xFF14705C)],
    [Color(0xFF93A5BC), Color(0xFF54657C)],
    [Color(0xFFB8AB9C), Color(0xFF6E6355)],
    [Color(0xFF7E93AC), Color(0xFF44586E)],
    [Color(0xFF9DB29A), Color(0xFF5C715A)],
    [Color(0xFFB09BA8), Color(0xFF6E5A66)],
    [Color(0xFF6FA8A0), Color(0xFF38655E)],
    [Color(0xFFA8A29E), Color(0xFF625E59)],
  ];

  static List<Color> avatar(int index) =>
      avatarColors[index.clamp(0, avatarColors.length - 1)];

  /// Trip cover gradients: near-black neutrals with a whisper of hue.
  /// Index 0–7 is stored by the backend.
  static const coverGradients = <List<Color>>[
    [Color(0xFF122019), Color(0xFF0A120E)],
    [Color(0xFF14181F), Color(0xFF0B0E13)],
    [Color(0xFF1C1A17), Color(0xFF100E0C)],
    [Color(0xFF10161C), Color(0xFF090D11)],
    [Color(0xFF171A1E), Color(0xFF0C0E11)],
    [Color(0xFF0E1A18), Color(0xFF080E0D)],
    [Color(0xFF1A171B), Color(0xFF0F0D10)],
    [Color(0xFF121820), Color(0xFF0A0F14)],
  ];

  /// One accent for every cover — mint.
  static const coverAccents = <Color>[
    mint,
    mint,
    mint,
    mint,
    mint,
    mint,
    mint,
    mint,
  ];

  /// Monochrome ramp for charts: one mint step, then neutral grays.
  static const chartRamp = <Color>[
    mint,
    Color(0xFFE3E8EF),
    Color(0xFFB4C0CF),
    Color(0xFF8494AA),
    Color(0xFF5F6E84),
    Color(0xFF42506A),
    Color(0xFF2C3849),
    Color(0xFF1D2735),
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
      onPrimary: Color(0xFF04241D),
      secondary: AppColors.iris,
      onSecondary: Color(0xFF0D0C2E),
      surface: AppColors.bgCard,
      onSurface: AppColors.ink,
      error: AppColors.coral,
      onError: Color(0xFF2B060D),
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
          systemNavigationBarColor: Colors.transparent,
          systemNavigationBarIconBrightness: Brightness.light,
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
        backgroundColor: const Color(0xFF1A2436),
        contentTextStyle: const TextStyle(color: AppColors.ink, fontSize: 14),
        behavior: SnackBarBehavior.floating,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: const Color(0xFF111828),
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        modalBarrierColor: Color(0xB3000000),
      ),
      textSelectionTheme: const TextSelectionThemeData(
        cursorColor: AppColors.mint,
        selectionColor: Color(0x5544E8C5),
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
          foregroundColor: const Color(0xFF04241D),
          minimumSize: const Size(0, 54),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: const Color(0xFF111828),
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.mint,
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
