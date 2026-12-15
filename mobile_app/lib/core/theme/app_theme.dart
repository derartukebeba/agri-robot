import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart';

const ColorScheme _lightColorScheme = ColorScheme(
  brightness: Brightness.light,
  primary: AppColors.forestGreen,
  onPrimary: AppColors.textOnGreen,
  primaryContainer: AppColors.softBlue,
  onPrimaryContainer: AppColors.forestGreen,
  secondary: AppColors.softBlue,
  onSecondary: AppColors.forestGreen,
  secondaryContainer: AppColors.softBlue,
  onSecondaryContainer: AppColors.forestGreen,
  tertiary: AppColors.forestGreen,
  onTertiary: AppColors.textOnGreen,
  error: AppColors.error,
  onError: AppColors.white,
  surface: AppColors.white,
  onSurface: AppColors.mainText,
  onSurfaceVariant: AppColors.mainText,
  outline: AppColors.softBlue,
  outlineVariant: AppColors.softBlue,
);

TextTheme _buildTextTheme(TextTheme base) {
  final interTheme = GoogleFonts.interTextTheme(base).apply(
    bodyColor: AppColors.mainText,
    displayColor: AppColors.mainText,
  );
  return interTheme.copyWith(
    headlineMedium: GoogleFonts.inter(
      fontSize: 28,
      fontWeight: FontWeight.w700,
      color: AppColors.mainText,
    ),
    titleMedium: GoogleFonts.inter(
      fontSize: 16,
      fontWeight: FontWeight.w600,
      color: AppColors.mainText,
    ),
    bodyMedium: GoogleFonts.inter(
      fontSize: 14,
      fontWeight: FontWeight.w400,
      color: AppColors.mainText,
    ),
  );
}

final ThemeData lightTheme = () {
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: _lightColorScheme,
    scaffoldBackgroundColor: AppColors.white,
  );
  final textTheme = _buildTextTheme(base.textTheme);
  final rounded12 = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(12),
  );
  final rounded16 = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(16),
  );

  return base.copyWith(
    textTheme: textTheme,
    appBarTheme: AppBarTheme(
      backgroundColor: AppColors.forestGreen,
      foregroundColor: AppColors.textOnGreen,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      iconTheme: const IconThemeData(color: AppColors.textOnGreen),
      actionsIconTheme: const IconThemeData(color: AppColors.textOnGreen),
      titleTextStyle: GoogleFonts.inter(
        fontSize: 20,
        fontWeight: FontWeight.w600,
        color: AppColors.textOnGreen,
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        shape: rounded12,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        textStyle: GoogleFonts.inter(
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.forestGreen,
        foregroundColor: AppColors.textOnGreen,
        elevation: 0,
        shape: rounded12,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        textStyle: GoogleFonts.inter(
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.forestGreen,
        side: const BorderSide(color: AppColors.forestGreen),
        shape: rounded12,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        textStyle: GoogleFonts.inter(
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.forestGreen,
        shape: rounded12,
        textStyle: GoogleFonts.inter(
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
    cardTheme: CardThemeData(
      color: AppColors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.softBlue, width: 1.2),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.softBlue.withValues(alpha: 0.35),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      labelStyle: GoogleFonts.inter(color: AppColors.mainText),
      floatingLabelStyle: GoogleFonts.inter(
        color: AppColors.forestGreen,
        fontWeight: FontWeight.w600,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.softBlue),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.softBlue),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.forestGreen, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.error, width: 2),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: AppColors.softBlue.withValues(alpha: 0.45),
      selectedColor: AppColors.forestGreen,
      side: const BorderSide(color: AppColors.softBlue),
      shape: rounded12,
      labelStyle: GoogleFonts.inter(
        fontSize: 13,
        fontWeight: FontWeight.w500,
        color: AppColors.mainText,
      ),
      secondaryLabelStyle: GoogleFonts.inter(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: AppColors.textOnGreen,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    ),
    listTileTheme: ListTileThemeData(
      tileColor: AppColors.white,
      iconColor: AppColors.forestGreen,
      textColor: AppColors.mainText,
      selectedColor: AppColors.forestGreen,
      selectedTileColor: AppColors.softBlue.withValues(alpha: 0.35),
      shape: rounded12,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: AppColors.white,
      surfaceTintColor: Colors.transparent,
      shape: rounded16,
      titleTextStyle: textTheme.titleMedium,
      contentTextStyle: textTheme.bodyMedium,
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: AppColors.forestGreen,
      contentTextStyle: GoogleFonts.inter(
        fontSize: 14,
        color: AppColors.textOnGreen,
      ),
      actionTextColor: AppColors.softBlue,
      behavior: SnackBarBehavior.floating,
      shape: rounded12,
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: AppColors.forestGreen,
      foregroundColor: AppColors.textOnGreen,
      shape: rounded16,
    ),
    tabBarTheme: TabBarThemeData(
      labelColor: AppColors.textOnGreen,
      unselectedLabelColor: AppColors.textOnGreen.withValues(alpha: 0.72),
      indicatorColor: AppColors.softBlue,
      dividerColor: Colors.transparent,
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) return AppColors.white;
        return AppColors.forestGreen;
      }),
      trackColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) return AppColors.forestGreen;
        return AppColors.softBlue.withValues(alpha: 0.45);
      }),
      trackOutlineColor: const WidgetStatePropertyAll(AppColors.softBlue),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        backgroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return AppColors.softBlue;
          return AppColors.white;
        }),
        foregroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return AppColors.forestGreen;
          return AppColors.mainText;
        }),
        side: const WidgetStatePropertyAll(BorderSide(color: AppColors.softBlue)),
        shape: WidgetStatePropertyAll(rounded12),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: AppColors.white,
      surfaceTintColor: Colors.transparent,
      indicatorColor: AppColors.softBlue,
      iconTheme: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return IconThemeData(
          color: selected ? AppColors.forestGreen : AppColors.mainText,
        );
      }),
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return GoogleFonts.inter(
          fontSize: 12,
          fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
          color: selected ? AppColors.forestGreen : AppColors.mainText,
        );
      }),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: AppColors.forestGreen,
      linearTrackColor: AppColors.softBlue,
      circularTrackColor: AppColors.softBlue,
    ),
  );
}();
