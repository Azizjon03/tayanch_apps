import 'package:flutter/material.dart';

/// Stitch design tokens — Midnight Navy & Gold (Dark mode).
/// Source: Stitch project `2693605382812542446` — "Legal Mobile Redesign".
class AppColors {
  AppColors._();

  // Brand
  static const Color navy = Color(0xFF0A2540);
  static const Color gold = Color(0xFFC9A267);
  static const Color blue = Color(0xFF388BFF);

  // Surfaces (dark mode)
  static const Color background = Color(0xFF05111F);
  static const Color surface = Color(0xFF0A2540);
  static const Color surfaceElevated = Color(0xFF132C4A);
  static const Color surfaceMuted = Color(0xFF1A3558);
  static const Color divider = Color(0xFF24406A);

  // Text (on dark surfaces)
  static const Color textPrimary = Color(0xFFFFFFFF);
  static const Color textSecondary = Color(0xFFB9C2D0);
  static const Color textMuted = Color(0xFF7A869A);
  static const Color textOnGold = Color(0xFF0A2540);

  // Status
  static const Color success = Color(0xFF2FCC71);
  static const Color error = Color(0xFFEF4444);
  static const Color warning = Color(0xFFF59E0B);
  static const Color info = Color(0xFF388BFF);

  // Status background tints (for pills on dark surfaces)
  static const Color successBg = Color(0x332FCC71);
  static const Color errorBg = Color(0x33EF4444);
  static const Color warningBg = Color(0x33F59E0B);
  static const Color infoBg = Color(0x33388BFF);
}
