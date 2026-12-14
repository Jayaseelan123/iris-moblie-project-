import 'package:flutter/material.dart';

/// IRIS AI Master Construction Management ERP Color Palette
/// Matches official IRIS Mobile Application UI Design & Technical Architecture specification.
class AppColors {
  // Primary Construction Emerald & Forest Teal Theme
  static const Color primary = Color(0xFF0E382F); // Deep Construction Emerald Brand & CTAs
  static const Color primaryAccent = Color(0xFF0E382F); // Primary Emerald Accent
  static const Color primaryLight = Color(0xFFE6F4EE); // Soft Mint / Emerald Highlight Pill
  static const Color primaryDark = Color(0xFF08231D); // Dark Forest Emerald
  static const Color primaryForest = Color(0xFF0E382F);

  // Construction Amber / Golden Orange Accent (Logo, Highlights, Warnings)
  static const Color amber = Color(0xFFF59E0B); // Vibrant Golden Amber
  static const Color amberDark = Color(0xFFD97706); // Deep Construction Amber
  static const Color amberLight = Color(0xFFFEF3C7); // Soft Amber Tint

  // Legacy compatibility aliases
  static const Color irisPurple = Color(0xFF7C3AED);
  static const Color irisPurpleLight = Color(0xFFF5F3FF);

  // Backgrounds & Surfaces
  static const Color background = Color(0xFFF8FAFC); // Clean Canvas
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceElevated = Color(0xFFF1F5F9);
  static const Color border = Color(0xFFE2E8F0);
  static const Color divider = Color(0xFFEEF2F6);

  // Typography
  static const Color textPrimary = Color(0xFF0F172A); // Slate 900
  static const Color textSecondary = Color(0xFF64748B); // Slate 500
  static const Color textMuted = Color(0xFF94A3B8); // Slate 400
  static const Color textWhite = Color(0xFFFFFFFF);

  // 4-KPI Grid Distinct Colors (Matching Screen 4)
  static const Color kpiProgress = Color(0xFF10B981); // Emerald Green
  static const Color kpiProgressBg = Color(0xFFECFDF5);
  static const Color kpiBudget = Color(0xFF8B5CF6); // Royal Purple
  static const Color kpiBudgetBg = Color(0xFFF5F3FF);
  static const Color kpiActual = Color(0xFF0284C7); // Sky Blue
  static const Color kpiActualBg = Color(0xFFF0F9FF);
  static const Color kpiWorkforce = Color(0xFFD97706); // Golden Amber
  static const Color kpiWorkforceBg = Color(0xFFFEF3C7);

  // Status & Highlights
  static const Color success = Color(0xFF10B981);
  static const Color successBg = Color(0xFFECFDF5);

  static const Color inProgress = Color(0xFF0284C7);
  static const Color inProgressBg = Color(0xFFF0F9FF);

  static const Color warning = Color(0xFFF59E0B);
  static const Color warningBg = Color(0xFFFFFBEB);

  static const Color danger = Color(0xFFEF4444);
  static const Color dangerBg = Color(0xFFFEF2F2);

  static const Color info = Color(0xFF0284C7);
  static const Color infoBg = Color(0xFFF0F9FF);
}
