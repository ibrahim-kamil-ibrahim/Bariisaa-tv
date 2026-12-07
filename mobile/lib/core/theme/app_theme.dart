import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:naik_mobile/shared/styles.dart';
import 'package:naik_mobile/core/theme/kids_brand.dart';
import 'package:naik_mobile/shared/animations/kids_motion.dart';

/// ─────────────────────────────────────────────────────────────
///  BARIISAA TV — brand theme: yellow-first with blue accents
///  Backgrounds/surfaces are warm yellow; blue is used for active
///  states, icons, and accents. White is used for cards/text
///  readability against yellow.
///
///  Canonical tokens come from [KidsBrand]. Legacy aliases
///  (sunnyYellow, skyBlue, darkNavy, etc.) are kept for
///  backward compatibility during migration.
/// ─────────────────────────────────────────────────────────────
class AppTheme {
  AppTheme._();

  // ═══════════════════════════════════════════════
  //  CANONICAL BRAND TOKENS (from KidsBrand)
  // ═══════════════════════════════════════════════
  static const Color sunny = KidsBrand.sunny;
  static const Color sunnyDeep = KidsBrand.sunnyDeep;
  static const Color sky = KidsBrand.sky;
  static const Color skyLight = KidsBrand.skyLight;
  static const Color mint = KidsBrand.mint;
  static const Color red = KidsBrand.red;
  static const Color purple = KidsBrand.purple;
  static const Color navy = KidsBrand.navy;
  static const Color deepNavy = KidsBrand.deepNavy;
  static const Color charcoal = KidsBrand.charcoal;
  static const Color silver = KidsBrand.silver;
  static const Color offWhite = KidsBrand.offWhite;
  static const Color white = KidsBrand.white;
  static const Color line = KidsBrand.line;
  static const Color lineStrong = KidsBrand.lineStrong;

  // ── Legacy aliases (kept for backward compatibility) ──
  static const Color sunnyYellow = sunny;       // #FFC53D — deprecated, use sunny
  static const Color warmOrange = Color(0xFFFF9800);
  static const Color skyBlue = sky;             // #2196F3 — deprecated, use sky
  static const Color skyBlueLight = skyLight;   // #81D4FA — deprecated, use skyLight
  static const Color playfulRed = red;          // #FF6B6B — deprecated, use red
  static const Color mintGreen = mint;          // #4FD1A5 — deprecated, use mint
  static const Color softPurple = purple;       // #B79CEC — deprecated, use purple
  static const Color softAmber = Color(0xFFFFB74D);
  static const Color darkNavy = navy;           // #1F2A4A — deprecated, use navy
  static const Color textDark = navy;           // alias
  static const Color textNavy = deepNavy;       // alias
  static const Color textSecondary = charcoal;  // alias
  static const Color textMuted = silver;        // alias
  static const Color surfaceWhite = white;      // alias
  static const Color surfaceOffWhite = offWhite;// alias
  static const Color bgYellow = sunny;          // alias — deprecated, use sunny
  static const Color gold = sunny;              // alias — deprecated, use sunny
  // Additional aliases for files still using old names
  static const Color accentBlue = sky;
  static const Color accentBlueLight = skyLight;
  static const Color errorRed = red;
  static const Color successGreen = mint;
  static const Color sectionPurple = purple;
  static const Color creamBg = sunny;

  // ── Additional semantic colors ──
  static const Color darkText = navy;
  static const Color cardShadow = Color(0x1A1F2A4A);
  static const Color textShadow = Color(0x401F2A4A);
  static const Color softGrey = Color(0xFFE8E8E8);

  // ── Parent-zone theme (separate, muted, adult) ──
  static const Color parentBg = Color(0xFFFFF8E1);
  static const Color parentCard = Color(0xFFFFFFFF);
  static const Color parentText = Color(0xFF444444);
  static const Color parentMuted = Color(0xFF999999);

  // ── Shape constants (from KidsBrand) ──
  static const double cardRadius = KidsBrand.radiusCard;
  static const double buttonRadius = KidsBrand.radiusButton;
  static const double chipRadius = KidsBrand.radiusPill;
  static const double blobRadius = KidsBrand.radiusCard;
  static const double minTapSize = KidsBrand.minTapTarget;

  // ── Font sizes (from KidsBrand type scale) ──
  static const double displaySize = 40;
  static const double headlineSize = 30;
  static const double titleSize = 24;
  static const double bodySize = 16;
  static const double captionSize = 14;

  static TextStyle get headingFont =>
      AppStyles.baloo2(fontWeight: FontWeight.w700, color: darkText);
  static TextStyle get bodyFont =>
      AppStyles.nunito(fontWeight: FontWeight.w600, color: darkText);

  // ── Soft shadow ──
  static List<BoxShadow> clayShadow({
    Color? color,
    double blur = 30,
    double dy = 10,
    double spread = -5,
  }) {
    return [
      BoxShadow(
        color: color ?? cardShadow,
        blurRadius: blur,
        offset: Offset(0, dy),
        spreadRadius: spread,
      ),
    ];
  }

  // ── Gradients (use KidsBrand canonical tokens) ──
  static LinearGradient heroGradient() => const LinearGradient(
    colors: [Color(0xFF1F2A4A), Color(0xFF2196F3)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static LinearGradient backgroundGradient() => const LinearGradient(
    colors: [KidsBrand.sunny, Color(0xFFFF9800)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static LinearGradient yellowOrangeGradient() => const LinearGradient(
    colors: [KidsBrand.sunny, Color(0xFFFF9800)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  // ── Shared decorations ──
  static BoxDecoration blobDecoration(Color color) => BoxDecoration(
    borderRadius: BorderRadius.circular(blobRadius),
    gradient: LinearGradient(
      colors: [color.withValues(alpha: 0.85), color],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ),
    boxShadow: clayShadow(
      color: color.withValues(alpha: 0.28),
      blur: 20,
      dy: 8,
      spread: -3,
    ),
  );

  static BoxDecoration cardDecoration() => BoxDecoration(
    color: offWhite,
    borderRadius: BorderRadius.circular(cardRadius),
    boxShadow: clayShadow(),
  );

  static BoxDecoration funButtonDecoration(Color color) => BoxDecoration(
    borderRadius: BorderRadius.circular(buttonRadius),
    gradient: LinearGradient(
      colors: [color.withValues(alpha: 0.95), color],
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
    ),
    boxShadow: clayShadow(
      color: color.withValues(alpha: 0.35),
      blur: 18,
      dy: 8,
      spread: -4,
    ),
  );

  // ── Profile screen decorations ──
  static LinearGradient shimmerGoldGradient() => LinearGradient(
    colors: [
      sunnyYellow.withValues(alpha: 0.0),
      sunnyYellow.withValues(alpha: 0.45),
      sunnyYellow.withValues(alpha: 0.0),
    ],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static BoxDecoration profileCardDecoration() => BoxDecoration(
    borderRadius: BorderRadius.circular(cardRadius),
    boxShadow: [
      BoxShadow(
        color: skyBlue.withValues(alpha: 0.18),
        blurRadius: 30,
        spreadRadius: 2,
      ),
      ...clayShadow(),
    ],
  );

  static BoxDecoration gridCardDecoration(Color color) => BoxDecoration(
    borderRadius: BorderRadius.circular(20),
    gradient: LinearGradient(
      colors: [color.withValues(alpha: 0.35), color.withValues(alpha: 0.18)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ),
    border: Border.all(color: color.withValues(alpha: 0.35)),
  );

  // ═══════════════════════════════════════════════
  //  LIGHT THEME — yellow primary surface, blue accent
  // ═══════════════════════════════════════════════
  static ThemeData lightTheme() {
    return ThemeData(
      useMaterial3: true,
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: BariisaaPageTransitionsBuilder(),
          TargetPlatform.iOS: BariisaaPageTransitionsBuilder(),
          TargetPlatform.macOS: BariisaaPageTransitionsBuilder(),
          TargetPlatform.windows: BariisaaPageTransitionsBuilder(),
          TargetPlatform.linux: BariisaaPageTransitionsBuilder(),
        },
      ),
      fontFamily: 'Nunito',
      fontFamilyFallback: const ['NotoSansEthiopic'],
      brightness: Brightness.light,
      scaffoldBackgroundColor: Colors.transparent,
      colorScheme: const ColorScheme.light(
        primary: sunnyYellow,
        onPrimary: deepNavy,
        secondary: skyBlue,
        onSecondary: white,
        tertiary: softPurple,
        onTertiary: darkNavy,
        surface: offWhite,
        onSurface: darkNavy,
        error: playfulRed,
        onError: white,
      ),
      textTheme: TextTheme(
        displayLarge: AppStyles.baloo2(
          fontSize: displaySize,
          fontWeight: FontWeight.w700,
          color: darkText,
          height: 1.1,
        ),
        displayMedium: AppStyles.baloo2(
          fontSize: 32,
          fontWeight: FontWeight.w700,
          color: darkText,
          height: 1.1,
        ),
        displaySmall: AppStyles.baloo2(
          fontSize: 28,
          fontWeight: FontWeight.w700,
          color: darkText,
          height: 1.1,
        ),
        headlineLarge: AppStyles.baloo2(
          fontSize: headlineSize,
          fontWeight: FontWeight.w700,
          color: darkText,
          height: 1.2,
        ),
        headlineMedium: AppStyles.baloo2(
          fontSize: headlineSize,
          fontWeight: FontWeight.w700,
          color: darkText,
          height: 1.2,
        ),
        headlineSmall: AppStyles.baloo2(
          fontSize: 26,
          fontWeight: FontWeight.w700,
          color: darkText,
          height: 1.2,
        ),
        titleLarge: AppStyles.baloo2(
          fontSize: titleSize,
          fontWeight: FontWeight.w700,
          color: darkText,
          height: 1.2,
        ),
        titleMedium: AppStyles.baloo2(
          fontSize: titleSize,
          fontWeight: FontWeight.w700,
          color: darkText,
          height: 1.2,
        ),
        titleSmall: AppStyles.baloo2(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: darkText,
          height: 1.2,
        ),
        bodyLarge: AppStyles.nunito(
          fontSize: bodySize,
          fontWeight: FontWeight.w600,
          color: darkText,
          height: 1.5,
        ),
        bodyMedium: AppStyles.nunito(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: darkText,
          height: 1.4,
        ),
        bodySmall: AppStyles.nunito(
          fontSize: captionSize,
          fontWeight: FontWeight.w500,
          color: silver,
          height: 1.3,
        ),
        labelLarge: AppStyles.nunito(
          fontSize: bodySize,
          fontWeight: FontWeight.w700,
          color: darkText,
        ),
        labelMedium: AppStyles.nunito(
          fontSize: 16,
          fontWeight: FontWeight.w700,
          color: darkText,
        ),
        labelSmall: AppStyles.nunito(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: silver,
        ),
      ).apply(bodyColor: darkText, displayColor: darkText),
      appBarTheme: AppBarTheme(
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: sunnyYellow,
        surfaceTintColor: Colors.transparent,
        foregroundColor: deepNavy,
        toolbarHeight: 68,
        titleSpacing: 12,
        systemOverlayStyle: SystemUiOverlayStyle.dark,
        iconTheme: const IconThemeData(size: 26, color: deepNavy),
        actionsIconTheme: const IconThemeData(size: 26, color: deepNavy),
        titleTextStyle: AppStyles.baloo2(
          fontSize: titleSize,
          fontWeight: FontWeight.w700,
          color: deepNavy,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: offWhite,
        shadowColor: cardShadow,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(cardRadius)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: offWhite,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(buttonRadius),
          borderSide: const BorderSide(color: skyBlue, width: 2),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(buttonRadius),
          borderSide: const BorderSide(color: skyBlue, width: 2),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(buttonRadius)),
          borderSide: const BorderSide(color: sunnyYellow, width: 3),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 24,
          vertical: 18,
        ),
        hintStyle: AppStyles.nunito(
          fontSize: 16,
          color: silver,
          fontWeight: FontWeight.w600,
        ),
        labelStyle: AppStyles.nunito(
          fontSize: 16,
          color: darkNavy,
          fontWeight: FontWeight.w700,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: sunnyYellow,
          foregroundColor: deepNavy,
          minimumSize: const Size(double.infinity, 60),
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 18),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(buttonRadius),
          ),
          textStyle: AppStyles.nunito(
            fontSize: 20,
            fontWeight: FontWeight.w800,
          ),
          elevation: 0,
          shadowColor: sunnyYellow.withValues(alpha: 0.35),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: skyBlue,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          textStyle: AppStyles.nunito(
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
          minimumSize: const Size(minTapSize, minTapSize),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: skyBlue,
          side: const BorderSide(color: skyBlue, width: 3),
          minimumSize: const Size(double.infinity, 60),
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 18),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(buttonRadius),
          ),
          textStyle: AppStyles.nunito(
            fontSize: 20,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: sunnyYellow,
        foregroundColor: deepNavy,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        elevation: 4,
        sizeConstraints: const BoxConstraints(minWidth: 68, minHeight: 68),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: skyBlue.withValues(alpha: 0.12),
        selectedColor: skyBlue,
        labelStyle: AppStyles.nunito(
          fontSize: 15,
          fontWeight: FontWeight.w700,
          color: deepNavy,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(chipRadius),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: sunnyYellow,
        indicatorColor: skyBlue.withValues(alpha: 0.22),
        surfaceTintColor: Colors.transparent,
        elevation: 4,
        shadowColor: cardShadow,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppStyles.nunito(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: skyBlue,
            );
          }
          return AppStyles.nunito(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: deepNavy,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const IconThemeData(size: 30, color: skyBlue);
          }
          return const IconThemeData(size: 28, color: deepNavy);
        }),
      ),
      sliderTheme: SliderThemeData(
        trackHeight: 8,
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 14),
        overlayShape: const RoundSliderOverlayShape(overlayRadius: 28),
        activeTrackColor: sunnyYellow,
        inactiveTrackColor: skyBlue.withValues(alpha: 0.35),
        thumbColor: sunnyYellow,
        overlayColor: sunnyYellow.withValues(alpha: 0.15),
      ),
      dialogTheme: DialogThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(blobRadius),
        ),
        elevation: 6,
        shadowColor: cardShadow,
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        elevation: 6,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(chipRadius),
        ),
        elevation: 6,
      ),
      dividerTheme: const DividerThemeData(
        color: Color(0xFFE8E8E8),
        thickness: 1,
        space: 1,
      ),
      iconTheme: const IconThemeData(size: 28, color: deepNavy),
    );
  }

  // ═══════════════════════════════════════════════
  //  DARK THEME — deep navy with yellow/blue accents
  // ═══════════════════════════════════════════════
  static ThemeData darkTheme() {
    const textMain = Color(0xFFF5F3E8);
    const textMuted = Color(0xFFB9C2D4);
    const surfaceDark = Color(0xFF2E3C5C);
    return ThemeData(
      useMaterial3: true,
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: BariisaaPageTransitionsBuilder(),
          TargetPlatform.iOS: BariisaaPageTransitionsBuilder(),
          TargetPlatform.macOS: BariisaaPageTransitionsBuilder(),
          TargetPlatform.windows: BariisaaPageTransitionsBuilder(),
          TargetPlatform.linux: BariisaaPageTransitionsBuilder(),
        },
      ),
      fontFamily: 'Nunito',
      fontFamilyFallback: const ['NotoSansEthiopic'],
      brightness: Brightness.dark,
      scaffoldBackgroundColor: Colors.transparent,
      colorScheme: const ColorScheme.dark(
        primary: sunnyYellow,
        onPrimary: deepNavy,
        secondary: skyBlue,
        onSecondary: white,
        tertiary: mintGreen,
        onTertiary: deepNavy,
        surface: surfaceDark,
        onSurface: textMain,
        error: playfulRed,
        onError: white,
      ),
      textTheme: TextTheme(
        displayLarge: AppStyles.baloo2(
          fontSize: displaySize,
          fontWeight: FontWeight.w700,
          color: textMain,
          height: 1.1,
        ),
        displayMedium: AppStyles.baloo2(
          fontSize: 32,
          fontWeight: FontWeight.w700,
          color: textMain,
          height: 1.1,
        ),
        displaySmall: AppStyles.baloo2(
          fontSize: 28,
          fontWeight: FontWeight.w700,
          color: textMain,
          height: 1.1,
        ),
        headlineLarge: AppStyles.baloo2(
          fontSize: headlineSize,
          fontWeight: FontWeight.w700,
          color: textMain,
          height: 1.2,
        ),
        headlineMedium: AppStyles.baloo2(
          fontSize: headlineSize,
          fontWeight: FontWeight.w700,
          color: textMain,
          height: 1.2,
        ),
        headlineSmall: AppStyles.baloo2(
          fontSize: 26,
          fontWeight: FontWeight.w700,
          color: textMain,
          height: 1.2,
        ),
        titleLarge: AppStyles.baloo2(
          fontSize: titleSize,
          fontWeight: FontWeight.w700,
          color: textMain,
          height: 1.2,
        ),
        titleMedium: AppStyles.baloo2(
          fontSize: titleSize,
          fontWeight: FontWeight.w700,
          color: textMain,
          height: 1.2,
        ),
        titleSmall: AppStyles.baloo2(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: textMain,
          height: 1.2,
        ),
        bodyLarge: AppStyles.nunito(
          fontSize: bodySize,
          fontWeight: FontWeight.w700,
          color: textMain,
          height: 1.5,
        ),
        bodyMedium: AppStyles.nunito(
          fontSize: 16,
          fontWeight: FontWeight.w700,
          color: textMain,
          height: 1.4,
        ),
        bodySmall: AppStyles.nunito(
          fontSize: captionSize,
          fontWeight: FontWeight.w600,
          color: textMuted,
          height: 1.3,
        ),
        labelLarge: AppStyles.nunito(
          fontSize: bodySize,
          fontWeight: FontWeight.w800,
          color: textMain,
        ),
        labelMedium: AppStyles.nunito(
          fontSize: 16,
          fontWeight: FontWeight.w800,
          color: textMain,
        ),
        labelSmall: AppStyles.nunito(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: textMuted,
        ),
      ).apply(bodyColor: textMain, displayColor: textMain),
      appBarTheme: AppBarTheme(
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: deepNavy,
        surfaceTintColor: Colors.transparent,
        foregroundColor: textMain,
        toolbarHeight: 68,
        titleSpacing: 12,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        iconTheme: const IconThemeData(size: 26, color: sunnyYellow),
        actionsIconTheme: const IconThemeData(size: 26, color: sunnyYellow),
        titleTextStyle: AppStyles.baloo2(
          fontSize: titleSize,
          fontWeight: FontWeight.w700,
          color: textMain,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: surfaceDark,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(cardRadius)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surfaceDark,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(buttonRadius),
          borderSide: const BorderSide(color: surfaceDark, width: 2),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(buttonRadius),
          borderSide: const BorderSide(color: surfaceDark, width: 2),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(buttonRadius)),
          borderSide: const BorderSide(color: sunnyYellow, width: 3),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 24,
          vertical: 18,
        ),
        hintStyle: AppStyles.nunito(
          fontSize: 16,
          color: textMuted,
          fontWeight: FontWeight.w600,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: sunnyYellow,
          foregroundColor: deepNavy,
          minimumSize: const Size(double.infinity, 60),
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 18),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(buttonRadius),
          ),
          textStyle: AppStyles.nunito(
            fontSize: 20,
            fontWeight: FontWeight.w800,
          ),
          elevation: 0,
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: sunnyYellow,
        foregroundColor: deepNavy,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        elevation: 4,
        sizeConstraints: const BoxConstraints(minWidth: 68, minHeight: 68),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surfaceDark,
        indicatorColor: sunnyYellow.withValues(alpha: 0.3),
        surfaceTintColor: Colors.transparent,
        elevation: 4,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppStyles.nunito(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: sunnyYellow,
            );
          }
          return AppStyles.nunito(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: textMuted,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const IconThemeData(size: 30, color: sunnyYellow);
          }
          return const IconThemeData(size: 28, color: textMuted);
        }),
      ),
      sliderTheme: SliderThemeData(
        trackHeight: 8,
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 14),
        overlayShape: const RoundSliderOverlayShape(overlayRadius: 28),
        activeTrackColor: sunnyYellow,
        inactiveTrackColor: surfaceDark,
        thumbColor: sunnyYellow,
        overlayColor: sunnyYellow.withValues(alpha: 0.15),
      ),
      dialogTheme: DialogThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(blobRadius),
        ),
        elevation: 6,
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        elevation: 6,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(chipRadius),
        ),
        elevation: 6,
      ),
      iconTheme: const IconThemeData(size: 28, color: textMain),
    );
  }

  // ═══════════════════════════════════════════════
  //  PARENT ZONE THEME
  // ═══════════════════════════════════════════════
  static ThemeData parentTheme() {
    final base = lightTheme();
    return base.copyWith(
      scaffoldBackgroundColor: parentBg,
      appBarTheme: base.appBarTheme.copyWith(
        backgroundColor: parentBg,
        foregroundColor: parentText,
        titleTextStyle: AppStyles.nunito(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: parentText,
        ),
      ),
      cardTheme: base.cardTheme.copyWith(color: parentCard),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: base.elevatedButtonTheme.style?.copyWith(
          backgroundColor: WidgetStateProperty.all(const Color(0xFF607D8B)),
          foregroundColor: WidgetStateProperty.all(white),
          minimumSize: WidgetStateProperty.all(const Size(double.infinity, 52)),
          padding: WidgetStateProperty.all(
            const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          ),
          shape: WidgetStateProperty.all(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          textStyle: WidgetStateProperty.all(
            AppStyles.nunito(fontSize: 16, fontWeight: FontWeight.w700),
          ),
        ),
      ),
      colorScheme: base.colorScheme.copyWith(
        primary: const Color(0xFF607D8B),
        secondary: const Color(0xFF78909C),
      ),
    );
  }
}

// Memoized themes — building ThemeData is expensive; never rebuild per frame.
final ThemeData appLightTheme = AppTheme.lightTheme();
final ThemeData appDarkTheme = AppTheme.darkTheme();
