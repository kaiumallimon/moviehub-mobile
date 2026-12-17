import 'package:cached_network_image/cached_network_image.dart';
import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/injection.dart';
import '../../../core/network/circle_ftp_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../home/data/movie_post.dart';
import '../../home/presentation/widgets/movie_card.dart';
import '../data/my_list_store.dart';

/// My Library, mirroring the desktop app: Continue Watching with progress,
/// Saved Watchlist, and clear-data options.
class MyListPage extends StatefulWidget {
  const MyListPage({super.key});

  @override
  State<MyListPage> createState() => _MyListPageState();
}

class _MyListPageState extends State<MyListPage> {
  List<({MoviePost post, double fraction})> _continue = const [];
  bool _loadingContinue = true;

  @override
  void initState() {
    super.initState();
    _loadContinue();
  }

  Future<void> _loadContinue() async {
    final store = sl<MyListStore>();
    final entries = store.continueWatching();
    final seen = <int>{};
    final out = <({MoviePost post, double fraction})>[];
    for (final e in entries) {
      if (!seen.add(e.id)) continue;
      try {
        final data = await sl<CircleFtpService>().postDetails(e.id);
        final map = data is Map && data['data'] is Map ? data['data'] : data;
        if (map is Map) {
          out.add((
            post: MoviePost.fromJson(Map<String, dynamic>.from(map)),
            fraction: e.total > 0 ? e.seconds / e.total : 0,
          ));
        }
      } catch (_) {}
    }
    if (mounted) {
      setState(() {
        _continue = out;
        _loadingContinue = false;
      });
    }
  }

  Future<void> _confirmClear(String title, VoidCallback action) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text(title),
        content: const Text('This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style:
                FilledButton.styleFrom(backgroundColor: AppColors.brand),
            child: const Text('Clear'),
          ),
        ],
      ),
    );
    if (ok == true) {
      action();
      setState(() {});
      _loadContinue();
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = sl<MyListStore>();
    final posts = store.all();
    final empty = posts.isEmpty && _continue.isEmpty && !_loadingContinue;

    return RefreshIndicator(
      color: AppColors.brand,
      backgroundColor: AppColors.surfaceElevated,
      displacement: 110,
      onRefresh: () async {
        setState(() {});
        await _loadContinue();
      },
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 120, 20, 0),
            sliver: SliverList.list(children: [
              Row(children: [
                const Expanded(
                  child: Text(
                    'Personal Streaming Library',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                      letterSpacing: 1.2,
                    ),
                  ),
                ),
                PopupMenuButton<String>(
                  color: AppColors.surfaceElevated,
                  icon: const Icon(FluentIcons.more_vertical_24_regular,
                      color: AppColors.textSecondary),
                  onSelected: (v) {
                    switch (v) {
                      case 'history':
                        _confirmClear('Clear Continue Watching?',
                            store.clearProgress);
                      case 'watchlist':
                        _confirmClear(
                            'Clear Saved Watchlist?', store.clearWatchlist);
                      case 'all':
                        _confirmClear('Wipe All Library Data?', () {
                          store.clearProgress();
                          store.clearWatchlist();
                        });
                    }
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(
                      value: 'history',
                      child: Text('Clear Continue Watching'),
                    ),
                    PopupMenuItem(
                      value: 'watchlist',
                      child: Text('Clear Saved Watchlist'),
                    ),
                    PopupMenuItem(
                      value: 'all',
                      child: Text('Wipe All Library Data'),
                    ),
                  ],
                ),
              ]),
              const SizedBox(height: 16),
              if (empty) ...[
                const SizedBox(height: 80),
                const Icon(FluentIcons.bookmark_24_regular,
                    color: AppColors.textSecondary, size: 48),
                const SizedBox(height: 16),
                const Text(
                  'Your Watchlist is Empty',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'BricolageGrotesque',
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Save movies and series to watch later.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.textSecondary),
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: () => context.go('/'),
                  style: FilledButton.styleFrom(
                      backgroundColor: AppColors.brand),
                  child: const Text('Explore Home Catalog'),
                ),
                const SizedBox(height: 10),
                OutlinedButton(
                  onPressed: () => context.go('/categories'),
                  child: const Text('Browse All Categories'),
                ),
              ],
              if (_continue.isNotEmpty) ...[
                _heading('Continue Watching'),
                const SizedBox(height: 12),
                SizedBox(
                  height: 110,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _continue.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 10),
                    itemBuilder: (_, i) {
                      final item = _continue[i];
                      return GestureDetector(
                        onTap: () => context.push(
                          '/my-list/details/${item.post.idInt}',
                          extra: item.post,
                        ),
                        child: SizedBox(
                          width: 180,
                          child: Column(children: [
                            Expanded(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    if (item.post.backdrop != null)
                                      CachedNetworkImage(
                                        imageUrl: item.post.backdrop!,
                                        fit: BoxFit.cover,
                                      )
                                    else
                                      Container(color: AppColors.surface),
                                    const Center(
                                      child: Icon(
                                        FluentIcons.play_circle_24_regular,
                                        color: Colors.white,
                                        size: 36,
                                      ),
                                    ),
                                    Positioned(
                                      top: 4,
                                      right: 4,
                                      child: GestureDetector(
                                        onTap: () {
                                          store.removeProgress(
                                              item.post.idInt);
                                          setState(() => _continue = [
                                                for (final e in _continue)
                                                  if (e.post.idInt !=
                                                      item.post.idInt)
                                                    e,
                                              ]);
                                        },
                                        child: Container(
                                          padding: const EdgeInsets.all(4),
                                          decoration: BoxDecoration(
                                            color: Colors.black
                                                .withValues(alpha: .6),
                                            shape: BoxShape.circle,
                                          ),
                                          child: const Icon(Icons.close,
                                              color: Colors.white, size: 14),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Row(children: [
                              Expanded(
                                child: Text(
                                  item.post.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: AppColors.textPrimary,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              const Text(
                                'Resume',
                                style: TextStyle(
                                    color: AppColors.brand,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700),
                              ),
                            ]),
                            const SizedBox(height: 4),
                            LinearProgressIndicator(
                              value: item.fraction.clamp(0, 1),
                              minHeight: 3,
                              color: AppColors.brand,
                              backgroundColor:
                                  Colors.white.withValues(alpha: .2),
                            ),
                          ]),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 28),
              ],
              if (posts.isNotEmpty) ...[
                _heading('Saved Watchlist'),
                const SizedBox(height: 4),
                Text(
                  '${posts.length} saved ${posts.length == 1 ? 'title' : 'titles'} · long-press to remove',
                  style: const TextStyle(
                      color: AppColors.textSecondary, fontSize: 12),
                ),
                const SizedBox(height: 12),
              ],
            ]),
          ),
          if (posts.isNotEmpty)
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 120),
              sliver: SliverGrid.builder(
                gridDelegate:
                    const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  crossAxisSpacing: 8,
                  mainAxisSpacing: 8,
                  childAspectRatio: 2 / 3,
                ),
                itemCount: posts.length,
                itemBuilder: (_, i) => GestureDetector(
                  onLongPress: () async {
                    await store.toggle(posts[i]);
                    if (mounted) setState(() {});
                  },
                  child: MovieCard(
                    post: posts[i],
                    width: double.infinity,
                    onTap: () => context.push(
                      '/my-list/details/${posts[i].idInt}',
                      extra: posts[i],
                    ),
                  ),
                ),
              ),
            )
          else
            const SliverToBoxAdapter(child: SizedBox(height: 120)),
        ],
      ),
    );
  }

  Widget _heading(String text) => Text(
        text,
        style: const TextStyle(
          fontFamily: 'BricolageGrotesque',
          fontSize: 20,
          fontWeight: FontWeight.w800,
          color: AppColors.textPrimary,
        ),
      );
}
