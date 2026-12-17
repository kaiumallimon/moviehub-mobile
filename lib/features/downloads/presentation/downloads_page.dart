import 'package:cached_network_image/cached_network_image.dart';
import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_snack_bar.dart';
import '../../details/data/post_details.dart';
import '../../player/presentation/player_page.dart';
import '../data/download_service.dart';

class DownloadsPage extends StatefulWidget {
  const DownloadsPage({super.key});
  @override
  State<DownloadsPage> createState() => _DownloadsPageState();
}

class _DownloadsPageState extends State<DownloadsPage> {
  @override
  void initState() {
    super.initState();
    DownloadService.instance.init();
  }

  String _size(int bytes) {
    if (bytes <= 0) return '';
    const units = ['B', 'KB', 'MB', 'GB'];
    var value = bytes.toDouble();
    var unit = 0;
    while (value >= 1024 && unit < units.length - 1) {
      value /= 1024;
      unit++;
    }
    return '${value.toStringAsFixed(value >= 100 ? 0 : 1)} ${units[unit]}';
  }

  String _statusText(DownloadRecord r) {
    switch (r.status) {
      case 'complete':
        return _size(r.fileSize).isEmpty
            ? 'Downloaded'
            : 'Downloaded • ${_size(r.fileSize)}';
      case 'running':
        return 'Downloading ${(r.progress * 100).round()}%';
      case 'paused':
        return 'Paused at ${(r.progress * 100).round()}%';
      case 'failed':
        return 'Failed — tap resume to retry';
      case 'canceled':
        return 'Canceled';
      default:
        return 'Queued';
    }
  }

  Future<void> _play(DownloadRecord r) async {
    final file = await DownloadService.instance.fileFor(r);
    if (!mounted) return;
    if (!await file.exists()) {
      showAppSnackBar(context, 'Downloaded file is missing');
      return;
    }
    context.push(
      '/player',
      extra: PlayerArgs(
        title: r.episodeTitle == null
            ? r.title
            : '${r.title} — ${r.episodeTitle}',
        url: file.path,
        postId: r.postId,
        episodes: [EpisodeItem(title: r.title, link: file.path)],
        episodeIndex: 0,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        leading: IconButton(
          onPressed: () => context.pop(),
          icon: const Icon(FluentIcons.arrow_left_24_regular),
        ),
        title: const Text(
          'Downloads',
          style: TextStyle(
            fontFamily: 'BricolageGrotesque',
            fontSize: 22,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: ValueListenableBuilder<List<DownloadRecord>>(
        valueListenable: DownloadService.instance.records,
        builder: (context, records, _) {
          if (records.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      FluentIcons.arrow_download_24_regular,
                      size: 48,
                      color: AppColors.textSecondary,
                    ),
                    SizedBox(height: 16),
                    Text(
                      'No downloads yet',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: 6),
                    Text(
                      'Download movies and episodes to watch offline.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
            itemCount: records.length,
            separatorBuilder: (_, __) =>
                const Divider(color: AppColors.border, height: 1),
            itemBuilder: (context, i) {
              final r = records[i];
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 14),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: SizedBox(
                        width: 54,
                        height: 76,
                        child: r.poster == null
                            ? Container(
                                color: AppColors.surfaceElevated,
                                child: const Icon(
                                  Icons.movie,
                                  color: AppColors.textSecondary,
                                ),
                              )
                            : CachedNetworkImage(
                                imageUrl: r.poster!,
                                fit: BoxFit.cover,
                              ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            r.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (r.episodeTitle != null) ...[
                            const SizedBox(height: 2),
                            Text(
                              r.episodeTitle!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                          const SizedBox(height: 6),
                          Text(
                            _statusText(r),
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          if (r.isActive || r.isPaused) ...[
                            const SizedBox(height: 8),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(999),
                              child: LinearProgressIndicator(
                                value: r.progress.clamp(0.0, 1.0),
                                minHeight: 4,
                                backgroundColor: AppColors.surfaceElevated,
                                color: AppColors.brand,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (r.isComplete)
                      IconButton(
                        onPressed: () => _play(r),
                        icon: const Icon(
                          FluentIcons.play_24_filled,
                          color: AppColors.brand,
                        ),
                      )
                    else if (r.isActive)
                      IconButton(
                        onPressed: () => DownloadService.instance.pause(r),
                        icon: const Icon(FluentIcons.pause_24_filled),
                      )
                    else
                      IconButton(
                        onPressed: () => DownloadService.instance.resume(r),
                        icon: const Icon(FluentIcons.arrow_download_24_regular),
                      ),
                    IconButton(
                      onPressed: () async {
                        await DownloadService.instance.delete(r);
                        if (context.mounted) {
                          showAppSnackBar(context, 'Download deleted');
                        }
                      },
                      icon: const Icon(
                        FluentIcons.delete_24_regular,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
