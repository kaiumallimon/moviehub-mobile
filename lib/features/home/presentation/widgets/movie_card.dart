import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_haptics.dart';
import '../../data/movie_post.dart';

/// Netflix-style card: poster-only, rounded, no text below.
class MovieCard extends StatelessWidget {
  const MovieCard({
    super.key,
    required this.post,
    this.onTap,
    this.width = 110,
  });
  final MoviePost post;
  final VoidCallback? onTap;
  final double width;
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap == null
          ? null
          : () {
              AppHaptics.light();
              onTap!();
            },
      child: ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: SizedBox(
          width: width,
          child: AspectRatio(
            aspectRatio: 2 / 3,
            child: post.poster == null
                ? Container(
                    color: AppColors.surfaceElevated,
                    child: const Icon(
                      Icons.movie,
                      color: AppColors.textSecondary,
                    ),
                  )
                : CachedNetworkImage(
                    imageUrl: post.poster!,
                    fit: BoxFit.cover,
                    placeholder: (_, __) =>
                        Container(color: AppColors.surfaceElevated),
                    errorWidget: (_, __, ___) => Container(
                      color: AppColors.surfaceElevated,
                      child: const Icon(
                        Icons.broken_image,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
