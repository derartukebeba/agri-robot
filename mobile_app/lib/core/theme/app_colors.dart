import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  static const Color forestGreen = Color(0xFF006633);
  static const Color softBlue = Color(0xFFADDFF1);
  static const Color white = Color(0xFFFFFFFF);
  static const Color textOnGreen = Color(0xFFFFFFFF);
  static const Color mainText = Color(0xFF1B2A22);

  // Status colors: use only for alerts, online/offline dots and sensor warnings.
  static const Color success = Color(0xFF2E7D32);
  static const Color warning = Color(0xFFF9A825);
  static const Color error = Color(0xFFC62828);
}

extension AppColorScheme on ColorScheme {
  Color get success => AppColors.success;
  Color get warning => AppColors.warning;
}
