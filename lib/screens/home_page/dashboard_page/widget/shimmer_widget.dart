import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

import '../../../../theme/app_colors.dart' as theme;

class DashboardShimmer extends StatelessWidget {
  const DashboardShimmer({super.key});

  static const Color _gradientStart = theme.AppColors.navy;
  static const Color _gradientEnd = theme.AppColors.surfaceElevated;
  static const Color _skeleton = theme.AppColors.surfaceMuted;

  Widget _box({
    double height = 12,
    double width = 100,
    double radius = 8,
    Color? color,
  }) {
    return Container(
      height: height,
      width: width,
      decoration: BoxDecoration(
        color: color ?? _skeleton,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }

  Widget _shimmer({required Widget child}) {
    return Shimmer.fromColors(
      baseColor: theme.AppColors.surfaceElevated,
      highlightColor: theme.AppColors.surfaceMuted,
      child: child,
    );
  }

  Widget _shimmerOnDark({required Widget child}) {
    return Shimmer.fromColors(
      baseColor: Colors.white.withValues(alpha: 0.25),
      highlightColor: Colors.white.withValues(alpha: 0.55),
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: theme.AppColors.background,
      body: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        child: Column(
          children: [
            Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [_gradientStart, _gradientEnd],
                ),
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(28),
                  bottomRight: Radius.circular(28),
                ),
              ),
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 48),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          _shimmerOnDark(
                            child: Container(
                              width: 44,
                              height: 44,
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _shimmerOnDark(
                                  child: _box(height: 14, width: 140),
                                ),
                                const SizedBox(height: 6),
                                _shimmerOnDark(
                                  child: _box(height: 10, width: 80),
                                ),
                              ],
                            ),
                          ),
                          _shimmerOnDark(
                            child: Container(
                              width: 40,
                              height: 40,
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          _shimmerOnDark(
                            child: Container(
                              width: 40,
                              height: 40,
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      _shimmerOnDark(
                        child: Container(
                          width: double.infinity,
                          height: 40,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Transform.translate(
              offset: const Offset(0, -32),
              child: Column(
                children: [
                  // Portfolio card
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 16),
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: theme.AppColors.surface,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: theme.AppColors.divider,
                        width: 0.5,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            _shimmer(
                              child: _box(height: 36, width: 36, radius: 10),
                            ),
                            const SizedBox(width: 10),
                            _shimmer(child: _box(height: 12, width: 90)),
                          ],
                        ),
                        const SizedBox(height: 18),
                        _shimmer(child: _box(height: 28, width: 220)),
                        const SizedBox(height: 18),
                        Container(height: 1, color: theme.AppColors.divider),
                        const SizedBox(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: List.generate(3, (_) {
                            return Column(
                              children: [
                                _shimmer(
                                  child:
                                      _box(height: 48, width: 48, radius: 14),
                                ),
                                const SizedBox(height: 8),
                                _shimmer(child: _box(height: 10, width: 50)),
                              ],
                            );
                          }),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Stats cards
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      children: [
                        Expanded(child: _buildStatsCardShimmer()),
                        const SizedBox(width: 12),
                        Expanded(child: _buildStatsCardShimmer()),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Company cards
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Column(
                      children: List.generate(3, (_) {
                        return Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: theme.AppColors.surface,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: theme.AppColors.divider,
                              width: 0.5,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: _shimmer(
                                      child: _box(height: 14, width: 180),
                                    ),
                                  ),
                                  _shimmer(
                                    child:
                                        _box(height: 22, width: 50, radius: 12),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              _shimmer(child: _box(height: 8, radius: 6)),
                              const SizedBox(height: 12),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      _shimmer(child: _box(height: 10, width: 60)),
                                      const SizedBox(height: 6),
                                      _shimmer(child: _box(height: 12, width: 90)),
                                    ],
                                  ),
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.end,
                                    children: [
                                      _shimmer(child: _box(height: 10, width: 60)),
                                      const SizedBox(height: 6),
                                      _shimmer(child: _box(height: 12, width: 90)),
                                    ],
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      }),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatsCardShimmer() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: theme.AppColors.divider, width: 0.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _shimmer(child: _box(height: 28, width: 28, radius: 8)),
              const SizedBox(width: 6),
              Expanded(child: _shimmer(child: _box(height: 12))),
            ],
          ),
          const SizedBox(height: 14),
          Center(
            child: _shimmer(
              child: Container(
                width: 110,
                height: 110,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white,
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          ...List.generate(
            3,
            (_) => Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  _shimmer(
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(child: _shimmer(child: _box(height: 10))),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
