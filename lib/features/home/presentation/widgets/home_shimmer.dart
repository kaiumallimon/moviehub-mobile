import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';
import '../../../../core/theme/app_colors.dart';
class HomeShimmer extends StatelessWidget {
  const HomeShimmer({super.key});
  Widget _box(double w, double h, {double r = 6}) => Container(
      width: w, height: h,
      decoration: BoxDecoration(color: AppColors.surfaceElevated, borderRadius: BorderRadius.circular(r)));
  @override
  Widget build(BuildContext context) {
    final heroH = MediaQuery.sizeOf(context).height * .72;
    return Shimmer.fromColors(
      baseColor: AppColors.surface,
      highlightColor: AppColors.surfaceElevated,
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: EdgeInsets.zero,
        children: [
          _box(double.infinity, heroH, r: 0),
          for (int s = 0; s < 3; s++) ...[
            Padding(padding: const EdgeInsets.fromLTRB(20, 20, 20, 12), child: _box(140, 20, r: 4)),
            SizedBox(height: 165, child: ListView.builder(
              scrollDirection: Axis.horizontal,
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 20),
              itemCount: 6,
              itemBuilder: (_, i) => Padding(
                  padding: EdgeInsets.only(right: i == 5 ? 0 : 8), child: _box(110, 165)),
            )),
          ],
        ],
      ),
    );
  }
}
