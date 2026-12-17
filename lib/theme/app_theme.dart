import 'package:flutter/material.dart';

/// Uygulamanın TÜM görsel sabitleri burada. Tasarımı değiştirmek için
/// yalnızca bu dosyayı düzenlemek yeterli olmalı.
class AppTokens {
  AppTokens._();

  // ---- Renkler: 'Küçük ve sönük' tasarımı (gri palet) ----
  static const Color bg = Color(0xFF0E1013);
  static const Color surface = Color(0xFF17181B);
  static const Color surfaceAlt = Color(0xFF202124);
  static const Color border = Color(0xFF282A2D);
  static const Color text = Color(0xFFDADCE0);
  static const Color textMuted = Color(0xFF9AA0A6);
  static const Color timeText = Color(0xFF9AA0A6);
  static const Color accent = Color(0xFF9AA0A6);
  static const Color accentText = Color(0xFF0E1013);
  /// Gönder butonu (sönük dolgu).
  static const Color sendFill = Color(0xFF3C4043);
  static const Color sendIcon = Color(0xFFDADCE0);
  static const Color danger = Color(0xFFC58A85);
  static const Color favorite = Color(0xFF9AA0A6);

  // ---- Yazı tipleri ----
  /// null = sistem varsayılanı.
  static const String? fontFamily = 'Newsreader';
  static const String monoFamily = 'IBMPlexMono';

  // ---- Yazı boyutları ----
  static const double sizeBodyDefault = 15;
  static const double sizeTime = 11;
  static const double sizeMeta = 11;
  static const double sizeTitle = 15;
  static const double sizeSubtitle = 11;
  static const double sizeSection = 12;
  static const double sizeReactionBadge = 12;
  static const double sizeReactionPicker = 28;
  static const double bodyHeight = 1.5;

  // ---- Köşe yarıçapları ----
  static const double radiusS = 6;
  static const double radiusM = 8;
  static const double radiusL = 22;

  // ---- Boşluklar ----
  static const double space2 = 2;
  static const double space4 = 4;
  static const double space8 = 8;
  static const double space12 = 12;
  static const double space16 = 16;
  static const double space24 = 24;

  // ---- Yerleşim ----
  /// Satırın solundaki saat sütununun genişliği.
  static const double timeColumnWidth = 52;
  static const EdgeInsets entryRowPadding =
      EdgeInsets.symmetric(horizontal: 20, vertical: 14);
  static const double entryContentGap = 8;
  static const double thumbSize = 84;
  static const double thumbGap = 6;
  static const double iconSizeSmall = 16;
  static const double histogramHeight = 120;
  static const double sizeNavLabel = 11;
  static const double sizeNavIcon = 22;
  static const double navBarHeight = 60;

  // ---- Hazır yazı stilleri ----
  static TextStyle body(double size) => TextStyle(
        fontFamily: fontFamily,
        fontSize: size,
        height: bodyHeight,
        color: text,
      );

  static TextStyle get timeStyle => const TextStyle(
        fontFamily: monoFamily,
        fontSize: sizeTime,
        color: timeText,
      );

  static TextStyle get metaStyle => const TextStyle(
        fontFamily: fontFamily,
        fontSize: sizeMeta,
        color: textMuted,
      );

  static TextStyle get sectionStyle => const TextStyle(
        fontFamily: fontFamily,
        fontSize: sizeSection,
        fontWeight: FontWeight.w600,
        color: textMuted,
      );
}

ThemeData buildTheme() {
  const scheme = ColorScheme.dark(
    primary: AppTokens.accent,
    onPrimary: AppTokens.accentText,
    secondary: AppTokens.accent,
    onSecondary: AppTokens.accentText,
    error: AppTokens.danger,
    onError: AppTokens.accentText,
    surface: AppTokens.bg,
    onSurface: AppTokens.text,
    onSurfaceVariant: AppTokens.textMuted,
    outline: AppTokens.border,
    outlineVariant: AppTokens.border,
    surfaceContainerLowest: AppTokens.bg,
    surfaceContainerLow: AppTokens.surface,
    surfaceContainer: AppTokens.surface,
    surfaceContainerHigh: AppTokens.surfaceAlt,
    surfaceContainerHighest: AppTokens.surfaceAlt,
  );

  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: scheme,
    fontFamily: AppTokens.fontFamily,
    scaffoldBackgroundColor: AppTokens.bg,
    canvasColor: AppTokens.bg,
    dividerColor: AppTokens.border,
    dividerTheme: const DividerThemeData(
      color: AppTokens.border,
      space: 1,
      thickness: 1,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: AppTokens.bg,
      foregroundColor: AppTokens.text,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleTextStyle: TextStyle(
        fontFamily: AppTokens.fontFamily,
        fontSize: AppTokens.sizeTitle,
        fontWeight: FontWeight.w600,
        color: AppTokens.text,
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AppTokens.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppTokens.radiusL),
        ),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: AppTokens.bg,
      surfaceTintColor: Colors.transparent,
      shadowColor: Colors.transparent,
      elevation: 0,
      height: AppTokens.navBarHeight,
      indicatorColor: AppTokens.surfaceAlt,
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      labelTextStyle: WidgetStateProperty.resolveWith<TextStyle>(
        (Set<WidgetState> states) => TextStyle(
          fontFamily: AppTokens.fontFamily,
          fontSize: AppTokens.sizeNavLabel,
          color: states.contains(WidgetState.selected)
              ? AppTokens.text
              : AppTokens.textMuted,
        ),
      ),
      iconTheme: WidgetStateProperty.resolveWith<IconThemeData>(
        (Set<WidgetState> states) => IconThemeData(
          size: AppTokens.sizeNavIcon,
          color: states.contains(WidgetState.selected)
              ? AppTokens.text
              : AppTokens.textMuted,
        ),
      ),
    ),
    popupMenuTheme: const PopupMenuThemeData(
      color: AppTokens.surfaceAlt,
      surfaceTintColor: Colors.transparent,
    ),
    snackBarTheme: const SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppTokens.surfaceAlt,
      contentTextStyle: TextStyle(color: AppTokens.text),
    ),
    listTileTheme: const ListTileThemeData(
      iconColor: AppTokens.textMuted,
      textColor: AppTokens.text,
    ),
    inputDecorationTheme: const InputDecorationTheme(
      hintStyle: TextStyle(color: AppTokens.textMuted),
    ),
    textSelectionTheme: const TextSelectionThemeData(
      cursorColor: AppTokens.textMuted,
    ),
  );
}
