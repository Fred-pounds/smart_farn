import 'package:flutter/material.dart';

class AppColors {
  static const Color primary = Color(0xFF2E7D32);
  static const Color secondary = Color(0xFF81C784);
  static const Color background = Color(0xFFF5F7F6);
  static const Color card = Colors.white;
  static const Color shadow = Color(0x1A000000);
  static const Color textPrimary = Color(0xFF1B1E1C);
  static const Color textSecondary = Color(0xFF5D6D64);
  static const Color deepGreen = Color(0xFF1B5E20);
  static const Color fieldLight = Color(0xFFE8F5E9);
  static const Color fieldAccent = Color(0xFFB7E4C7);
  static const Color outline = Color(0xFFCED8D2);
  static const Color success = Color(0xFF2E7D32);
  static const Color warning = Color(0xFFF9A825);
  static const Color info = Color(0xFF0277BD);

  static final ColorScheme scheme = ColorScheme.fromSeed(
    seedColor: primary,
    brightness: Brightness.light,
  ).copyWith(
    primary: primary,
    secondary: secondary,
    surface: card,
    background: background,
    outline: outline,
  );
}
