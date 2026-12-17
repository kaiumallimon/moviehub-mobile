import 'package:cached_network_image/cached_network_image.dart';
import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_snack_bar.dart';
import '../../../core/widgets/empty_state.dart';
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

  String _speed(double mbps) => mbps >= 1
      ? '${mbps.toStringAsFixed(1)} MB/s'
      : '${(mbps * 1024).round()} KB/s';

  String _eta(int seconds) {
    if (seconds < 60) return '${seconds}s';
    if (seconds < 3600) return '${(seconds / 60).ceil()} min';
    final h = seconds ~/ 3600;
    final m = ((seconds % 3600) / 60).ceil();
    return m == 0 ? '${h}h' : '${h}h ${m}m';
  }

  String _statusText(DownloadRecord r) {
    switch (r.status) {
      case 'complete':
        return _size(r.fileSize).isEmpty
            ? 'Downloaded'
            : 'Downloaded • ${_size(r.fileSize)}';
      case 'running':
        final parts = <String>[
          'Downloading ${(r.progress * 100).round()}%',
          if (r.fileSize > 0)
            '${_size(r.downloadedBytes)} of ${_size(r.fileSize)}',
          if (r.speedMBps > 0) _speed(r.speedMBps),
          if (r.etaSeconds > 0) '${_eta(r.etaSeconds)} left',
        ];
        return parts.join(' • ');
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

  Widget _storageGraph(List<DownloadRecord> records) {
    final complete = records.where((r) => r.isComplete).toList();
    final counted = records
        .where((r) => r.status != 'failed' && r.status != 'canceled')
        .toList();
    final total = counted.fold<int>(0, (sum, r) => sum + r.downloadedBytes);
    final movies = counted
        .where((r) => r.episodeTitle == null)
        .fold<int>(0, (sum, r) => sum + r.downloadedBytes);
    final episodes = total - movies;
    final active = records.where((r) => r.isActive || r.isPaused).length;
    const movieColor = AppColors.brand;
    const episodeColor = Color(0xFF22D3EE);
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: .07)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                FluentIcons.storage_24_regular,
                size: 20,
                color: AppColors.textSecondary,
              ),
              const SizedBox(width: 10),
              const Text(
                'Storage used',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
              ),
              const Spacer(),
              Text(
                total == 0 ? '0 MB' : _size(total),
                style: const TextStyle(
                  fontFamily: 'BricolageGrotesque',
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: SizedBox(
              height: 10,
              child: total == 0
                  ? Container(color: AppColors.surfaceElevated)
                  : Row(
                      children: [
                        if (movies > 0)
                          Expanded(
                            flex: movies,
                            child: Container(color: movieColor),
                          ),
                        if (episodes > 0)
                          Expanded(
                            flex: episodes,
                            child: Container(color: episodeColor),
                          ),
                      ],
                    ),
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 18,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _legend(movieColor, 'Movies', _size(movies)),
              _legend(episodeColor, 'Episodes', _size(episodes)),
              Text(
                '${complete.length} downloaded'
                '${active > 0 ? ' · $active in progress' : ''}',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _legend(Color color, String label, String value) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          value.isEmpty ? label : '$label $value',
          style: const TextStyle(
            fontSize: 12,
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      extendBodyBehindAppBar: true,
      body: ValueListenableBuilder<List<DownloadRecord>>(
        valueListenable: DownloadService.instance.records,
        builder: (context, records, _) {
          if (records.isEmpty) {
            return const Center(
              child: EmptyState(
                icon: FluentIcons.arrow_download_24_regular,
                title: 'No downloads yet',
                message:
                    'Download movies and episodes to watch offline, anytime.',
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(20, 120, 20, 40),
            itemCount: records.length + 1,
            separatorBuilder: (_, i) => i == 0
                ? const SizedBox(height: 6)
                : const Divider(color: AppColors.border, height: 1),
            itemBuilder: (context, i) {
              if (i == 0) return _storageGraph(records);
              final r = records[i - 1];
              return InkWell(
                onTap: () => context.push('/downloads/details/${r.postId}'),
                child: Padding(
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
                          icon: const Icon(
                            FluentIcons.play_24_filled,
                            color: AppColors.brand,
                          ),
                        ),
                      IconButton(
                        onPressed: () async {
                          final name = r.episodeTitle == null
                              ? r.title
                              : '${r.title} — ${r.episodeTitle}';
                          final confirmed = await showDialog<bool>(
                            context: context,
                            builder: (dialogContext) => AlertDialog(
                              backgroundColor: AppColors.surface,
                              title: const Text('Delete download?'),
                              content: Text(
                                'Delete "$name"? You can download it '
                                'again anytime.',
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () =>
                                      Navigator.pop(dialogContext, false),
                                  child: const Text('Cancel'),
                                ),
                                FilledButton(
                                  onPressed: () =>
                                      Navigator.pop(dialogContext, true),
                                  style: FilledButton.styleFrom(
                                    backgroundColor: AppColors.brand,
                                  ),
                                  child: const Text('Delete'),
                                ),
                              ],
                            ),
                          );
                          if (confirmed != true) return;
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
                ),
              );
            },
          );
        },
      ),
    );
  }
}
