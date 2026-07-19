import 'package:flutter/material.dart';

class AppColors {
  // Primary Theme Colors - Your Requested Colors
  static const Color primary = Color(0xFF3B5E3B);      // Dark Green
  static const Color primaryLight = Color(0xFF4A7A4A);  // Light Green
  static const Color primaryDark = Color(0xFF2D4A2D);   // Darker Green
  static const Color secondary = Color(0xFFAC8E68);     // Warm Beige
  static const Color secondaryLight = Color(0xFFC4A88A); // Light Beige
  static const Color secondaryDark = Color(0xFF8A6E4A);  // Dark Beige

  // ✅ ADDED: backgroundGrey
  static const Color backgroundGrey = Color(0xFFF5F0EB); // Warm Off-white

  // Status Colors
  static const Color success = Color(0xFF2E7D32);
  static const Color warning = Color(0xFFE8A838);
  static const Color danger = Color(0xFFC62828);
  static const Color info = Color(0xFF0288D1);

  // Background & Surface
  static const Color background = Color(0xFFF5F0EB);    // Warm Off-white
  static const Color cardBg = Colors.white;
  static const Color cardBgLight = Color(0xFFFAF8F5);

  // Text Colors
  static const Color textDark = Color(0xFF1A1A1A);
  static const Color textGrey = Color(0xFF6B7280);
  static const Color textLight = Color(0xFF9E9E9E);
  static const Color textWhite = Colors.white;

  // Gradients
  static const LinearGradient primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFF3B5E3B),
      Color(0xFF4A7A4A),
    ],
  );

  static const LinearGradient secondaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFFAC8E68),
      Color(0xFFC4A88A),
    ],
  );

  static const LinearGradient backgroundGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFFF5F0EB),
      Color(0xFFFAF8F5),
    ],
  );

  static const LinearGradient cardGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Colors.white,
      Color(0xFFFDFCFA),
    ],
  );

  static const LinearGradient welcomeGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFF3B5E3B),
      Color(0xFF4A7A4A),
      Color(0xFFAC8E68),
    ],
    stops: [0.0, 0.7, 1.0],
  );
}