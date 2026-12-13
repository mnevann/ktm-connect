import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_colors.dart';

ThemeData buildAppTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.brown,
    primary: AppColors.brown,
    onPrimary: AppColors.white,
    secondary: AppColors.gold,
    onSecondary: AppColors.white,
    surface: AppColors.white,
    onSurface: AppColors.brown,
  );

  final base = ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    fontFamily: AppFonts.sans,
  );

  return base.copyWith(
    scaffoldBackgroundColor: AppColors.white,
    textTheme: base.textTheme.apply(
      bodyColor: AppColors.brown,
      displayColor: AppColors.brown,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.brown,
      foregroundColor: AppColors.white,
      elevation: 0,
      scrolledUnderElevation: 0,
      systemOverlayStyle: SystemUiOverlayStyle.light,
      titleTextStyle: TextStyle(
        fontFamily: AppFonts.serif,
        fontWeight: FontWeight.w600,
        fontSize: 22,
        color: AppColors.white,
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: AppColors.white,
      surfaceTintColor: Colors.transparent,
      indicatorColor: AppColors.goldLight,
      height: 68,
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          color: states.contains(WidgetState.selected)
              ? AppColors.brown
              : AppColors.textMuted,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          fontFamily: AppFonts.sans,
          fontSize: 12,
          color: states.contains(WidgetState.selected)
              ? AppColors.brown
              : AppColors.textMuted,
          fontWeight: states.contains(WidgetState.selected)
              ? FontWeight.w700
              : FontWeight.w500,
        ),
      ),
    ),
    chipTheme: base.chipTheme.copyWith(
      backgroundColor: AppColors.white,
      selectedColor: AppColors.brown,
      side: const BorderSide(color: AppColors.line),
      labelStyle: const TextStyle(
        fontFamily: AppFonts.sans,
        fontWeight: FontWeight.w600,
        fontSize: 13,
        color: AppColors.brown,
      ),
      secondaryLabelStyle: const TextStyle(
        fontFamily: AppFonts.sans,
        fontWeight: FontWeight.w600,
        fontSize: 13,
        color: AppColors.white,
      ),
      shape: const StadiumBorder(),
      showCheckmark: false,
      padding: const EdgeInsets.symmetric(horizontal: 6),
    ),
    dividerColor: AppColors.line,
    splashFactory: InkSparkle.splashFactory,
  );
}
