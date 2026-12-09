import 'package:flutter/material.dart';

class AppColors {
  // Haldiram's Signature Royal Red & Gold Palette
  static const Color primary = Color(0xFFC62828); // Royal Haldiram Crimson Red
  static const Color primaryDark = Color(0xFF8E0000);
  static const Color primaryLight = Color(0xFFFF5F52);
  
  static const Color gold = Color(0xFFEAA023); // Haldiram Rich Heritage Gold
  static const Color goldDark = Color(0xFFC78300);
  static const Color goldLight = Color(0xFFFFF3D6);
  
  static const Color creamBg = Color(0xFFFAF7F2); // Warm royal off-white
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceLight = Color(0xFFF4EFE6);
  
  static const Color textPrimary = Color(0xFF1F1F1F);
  static const Color textSecondary = Color(0xFF6B7280);
  static const Color textMuted = Color(0xFF9CA3AF);
  static const Color textLight = Color(0xFFFFFFFF);
  
  static const Color vegGreen = Color(0xFF16A34A); // Standard 100% Veg Symbol Green
  static const Color vegGreenBg = Color(0xFFDCFCE7);
  
  static const Color accentOrange = Color(0xFFEA580C);
  static const Color accentYellow = Color(0xFFFBBF24);
  
  static const Color border = Color(0xFFE5E7EB);
  static const Color divider = Color(0xFFF3F4F6);
  
  // Gradients
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [Color(0xFFC62828), Color(0xFF9B111E)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient goldGradient = LinearGradient(
    colors: [Color(0xFFFFD54F), Color(0xFFFFA000)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient heroCardGradient = LinearGradient(
    colors: [Color(0xFF9B111E), Color(0xFF5D0008)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}
