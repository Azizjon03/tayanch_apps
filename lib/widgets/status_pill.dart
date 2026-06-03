import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';

enum StatusTone { success, error, warning, info, neutral }

/// Small pill used for status tags, counts, and category chips.
class StatusPill extends StatelessWidget {
  const StatusPill({
    super.key,
    required this.label,
    this.tone = StatusTone.info,
    this.icon,
    this.compact = false,
  });

  final String label;
  final StatusTone tone;
  final IconData? icon;
  final bool compact;

  ({Color fg, Color bg}) get _colors => switch (tone) {
        StatusTone.success =>
          (fg: AppColors.success, bg: AppColors.successBg),
        StatusTone.error => (fg: AppColors.error, bg: AppColors.errorBg),
        StatusTone.warning => (fg: AppColors.warning, bg: AppColors.warningBg),
        StatusTone.info => (fg: AppColors.info, bg: AppColors.infoBg),
        StatusTone.neutral => (fg: AppColors.textSecondary, bg: AppColors.surfaceElevated),
      };

  @override
  Widget build(BuildContext context) {
    final c = _colors;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? AppSpacing.sm : AppSpacing.md,
        vertical: compact ? 2 : AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: c.bg,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: compact ? 12 : 14, color: c.fg),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: (compact
                    ? AppTextStyles.labelSmall
                    : AppTextStyles.labelMedium)
                .copyWith(color: c.fg),
          ),
        ],
      ),
    );
  }
}
