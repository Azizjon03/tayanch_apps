import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Gold count badge (e.g. unread notifications, unsent items).
class AppBadge extends StatelessWidget {
  const AppBadge({
    super.key,
    required this.count,
    this.child,
    this.maxCount = 99,
  });

  final int count;
  final Widget? child;
  final int maxCount;

  @override
  Widget build(BuildContext context) {
    if (count <= 0) return child ?? const SizedBox.shrink();

    final label = count > maxCount ? '$maxCount+' : '$count';

    final dot = Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      constraints: const BoxConstraints(minWidth: 20, minHeight: 20),
      decoration: BoxDecoration(
        color: AppColors.gold,
        borderRadius: BorderRadius.circular(999),
      ),
      alignment: Alignment.center,
      child: Text(
        label,
        style: const TextStyle(
          color: AppColors.textOnGold,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );

    if (child == null) return dot;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        child!,
        Positioned(top: -6, right: -6, child: dot),
      ],
    );
  }
}
