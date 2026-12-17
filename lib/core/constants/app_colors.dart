import 'package:flutter/material.dart';

/// IRIS Construction Management ERP Color Palette
/// Matches the Projects & Sites green-and-white reference design system.
class AppColors {
  // Primary Green & White Reference Theme
  static const Color primary = Color(0xFF075B43); // Primary Green
  static const Color primaryDark = Color(0xFF064B3B); // Dark Green
  static const Color primaryAccent = Color(0xFF16864D); // Secondary Green
  static const Color primaryLight = Color(0xFFEAF7EF); // Light Green
  static const Color primaryTint = Color(0xFFF0FAF6); // Very Light Green
  static const Color primaryForest = Color(0xFF075B43);

  // Construction Amber / Golden Orange Accent (Highlights, Warnings)
  static const Color amber = Color(0xFFE9A23B);
  static const Color amberDark = Color(0xFFD97706);
  static const Color amberLight = Color(0xFFFFF8EB);

  // Legacy compatibility aliases
  static const Color irisPurple = Color(0xFF075B43);
  static const Color irisPurpleLight = Color(0xFFEAF7EF);

  // Backgrounds & Surfaces
  static const Color background = Color(0xFFF7F9F8); // Light Grey Background
  static const Color surface = Color(0xFFFFFFFF); // White Background
  static const Color surfaceElevated = Color(0xFFF0FAF6); // Very Light Green
  static const Color border = Color(0xFFE1E7E5); // Subtle Border
  static const Color divider = Color(0xFFE1E7E5);

  // Typography
  static const Color textPrimary = Color(0xFF172033); // Main Text
  static const Color textSecondary = Color(0xFF68717D); // Secondary Text
  static const Color textMuted = Color(0xFF68717D);
  static const Color textWhite = Color(0xFFFFFFFF);

  // 4-KPI Grid Colors
  static const Color kpiProgress = Color(0xFF218A4A);
  static const Color kpiProgressBg = Color(0xFFEAF7EF);
  static const Color kpiBudget = Color(0xFF075B43);
  static const Color kpiBudgetBg = Color(0xFFF0FAF6);
  static const Color kpiActual = Color(0xFF2875B5);
  static const Color kpiActualBg = Color(0xFFEFF6FC);
  static const Color kpiWorkforce = Color(0xFFE9A23B);
  static const Color kpiWorkforceBg = Color(0xFFFFF8EB);

  // Status & Highlights
  static const Color success = Color(0xFF218A4A);
  static const Color successBg = Color(0xFFEAF7EF);

  static const Color inProgress = Color(0xFF2875B5);
  static const Color inProgressBg = Color(0xFFEFF6FC);

  static const Color warning = Color(0xFFE9A23B);
  static const Color warningBg = Color(0xFFFFF8EB);

  static const Color danger = Color(0xFFD64545);
  static const Color dangerBg = Color(0xFFFEF2F2);

  static const Color info = Color(0xFF2875B5);
  static const Color infoBg = Color(0xFFEFF6FC);
}
