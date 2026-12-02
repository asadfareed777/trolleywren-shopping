import 'package:flutter/material.dart';

import '../core/domain/product.dart';

abstract final class TrolleywrenColors {
  static const brand = Color(0xFF6C47FF);
  static const brandDark = Color(0xFF4B2BD6);
  static const soft = Color(0xFFEFEBFF);
  static const ink = Color(0xFF15121F);
  static const muted = Color(0xFF6E6A85);
  static const line = Color(0xFFE9E7F2);
  static const background = Color(0xFFF6F5FB);
  static const sun = Color(0xFFFFB020);
  static const mint = Color(0xFF16A34A);
  static const rose = Color(0xFFE11D48);
}

extension CategoryTint on ProductCategory {
  /// Soft studio-backdrop gradient used behind product art.
  List<Color> get tint => switch (this) {
        ProductCategory.audio => const [Color(0xFFEDE9FF), Color(0xFFD9D0FF)],
        ProductCategory.wearables => const [Color(0xFFE0F2FE), Color(0xFFBAE6FD)],
        ProductCategory.shoes => const [Color(0xFFECFCCB), Color(0xFFD9F99D)],
        ProductCategory.bags => const [Color(0xFFFFEDD5), Color(0xFFFED7AA)],
        ProductCategory.home => const [Color(0xFFDCFCE7), Color(0xFFBBF7D0)],
        ProductCategory.kitchen => const [Color(0xFFFEF3C7), Color(0xFFFDE68A)],
        ProductCategory.accessories => const [Color(0xFFFCE7F3), Color(0xFFFBCFE8)],
      };
}

ThemeData buildTrolleywrenTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: TrolleywrenColors.brand,
    primary: TrolleywrenColors.brand,
    surface: Colors.white,
  );
  final border = OutlineInputBorder(
    borderRadius: BorderRadius.circular(14),
    borderSide: const BorderSide(color: TrolleywrenColors.line),
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: TrolleywrenColors.background,
    appBarTheme: const AppBarTheme(
      backgroundColor: TrolleywrenColors.background,
      foregroundColor: TrolleywrenColors.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: TrolleywrenColors.ink),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: TrolleywrenColors.brand,
        foregroundColor: Colors.white,
        minimumSize: const Size(64, 54),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: border,
      enabledBorder: border,
      focusedBorder: border.copyWith(borderSide: const BorderSide(color: TrolleywrenColors.brand, width: 1.6)),
      errorBorder: border.copyWith(borderSide: const BorderSide(color: TrolleywrenColors.rose)),
      focusedErrorBorder: border.copyWith(borderSide: const BorderSide(color: TrolleywrenColors.rose, width: 1.6)),
      hintStyle: const TextStyle(color: TrolleywrenColors.muted),
    ),
    navigationBarTheme: const NavigationBarThemeData(
      backgroundColor: Colors.white,
      indicatorColor: TrolleywrenColors.soft,
      surfaceTintColor: Colors.transparent,
      height: 68,
      labelTextStyle: WidgetStatePropertyAll(TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
    ),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
    dividerTheme: const DividerThemeData(color: TrolleywrenColors.line, space: 1),
  );
}
