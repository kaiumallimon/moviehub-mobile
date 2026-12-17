import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';
import '../theme/app_colors.dart';

/// Shimmer placeholder matching a poster card.
class PosterShimmer extends StatelessWidget {
  const PosterShimmer({super.key});
  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: AppColors.surface,
      highlightColor: AppColors.surfaceElevated,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(6),
        ),
      ),
    );
  }
}

/// Full poster-grid shimmer matching the 3-column category/search grid.
class PosterGridShimmer extends StatelessWidget {
  const PosterGridShimmer({super.key, this.count = 12});
  final int count;
  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 132, 20, 40),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3, crossAxisSpacing: 8, mainAxisSpacing: 8, childAspectRatio: 2 / 3),
      itemCount: count,
      itemBuilder: (_, __) => const PosterShimmer(),
    );
  }
}
