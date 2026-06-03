import 'package:flutter/material.dart';

import '../theme/app_colors.dart' as app;

/// Legacy color constants — mapped onto the Stitch Midnight Navy & Gold palette
/// so older screens pick up the new dark theme without touching every call site.
/// Prefer `AppColors` (from `theme/app_colors.dart`) for new code.
class AppColors {
  // Brand
  static const Color primaryColor = app.AppColors.gold;
  static const Color secondaryColor = app.AppColors.gold;

  // Text
  static const Color textColor = app.AppColors.textPrimary;
  static const Color textColorBlack = app.AppColors.textPrimary;
  static const Color subTextColor = app.AppColors.textSecondary;
  static const Color dashboardtextcolor2 = app.AppColors.textPrimary;

  // Surfaces
  static const Color mainBackColor = app.AppColors.background;
  static const Color mainBacColor = app.AppColors.background;
  static const Color subColor = app.AppColors.surface;

  // Bottom nav
  static const Color bottomnavigationColor = app.AppColors.textMuted;
  static const Color bottomActivColor = app.AppColors.gold;

  // Login
  static const Color loginBorderColor = app.AppColors.divider;
  static const Color loginBorderActivColor = app.AppColors.gold;
  static const Color loginButtonColor = app.AppColors.gold;
  static const Color loginButtonNotActivColor = app.AppColors.surfaceMuted;

  // Status
  static const Color successDialogColor = app.AppColors.success;

  // Accent
  static const Color mainColor = app.AppColors.blue;
}
