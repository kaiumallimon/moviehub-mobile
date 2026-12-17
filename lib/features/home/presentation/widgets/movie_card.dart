import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../data/movie_post.dart';
class MovieCard extends StatelessWidget {
  const MovieCard({super.key, required this.post, this.onTap});
  final MoviePost post;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 128,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: AspectRatio(
                aspectRatio: 2 / 3,
                child: post.poster == null
                    ? Container(color: AppColors.surfaceElevated, child: const Icon(Icons.movie, color: AppColors.textSecondary))
                    : CachedNetworkImage(imageUrl: post.poster!, fit: BoxFit.cover,
                        placeholder: (_, __) => Container(color: AppColors.surfaceElevated),
                        errorWidget: (_, __, ___) => Container(color: AppColors.surfaceElevated, child: const Icon(Icons.broken_image, color: AppColors.textSecondary))),
              ),
            ),
            const SizedBox(height: 8),
            Text(post.title, maxLines: 2, overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
            if (post.year != null || post.rating != null)
              Text([post.year, if (post.rating != null) '★ ${post.rating}'].whereType<String>().join('  '),
                  style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
          ],
        ),
      ),
    );
  }
}
