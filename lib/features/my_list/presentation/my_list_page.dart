import 'package:cached_network_image/cached_network_image.dart';
import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/injection.dart';
import '../../../core/network/circle_ftp_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/empty_state.dart';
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
    MyListStore.libraryVersion.addListener(_onLibraryChanged);
    _loadContinue();
  }

  void _onLibraryChanged() {
    if (!mounted) return;
    setState(() => _continue = const []);
    _loadContinue();
  }

  @override
  void dispose() {
    MyListStore.libraryVersion.removeListener(_onLibraryChanged);
    super.dispose();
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

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: MyListStore.libraryVersion,
      builder: (context, _, _) => _buildLibrary(context),
    );
  }

  Widget _buildLibrary(BuildContext context) {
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
            sliver: SliverList.list(
              children: [
                if (empty) ...[
                  const SizedBox(height: 72),
                  EmptyState(
                    icon: FluentIcons.bookmark_24_regular,
                    title: 'Your Watchlist is Empty',
                    message: 'Save movies and series to watch later. They will show up here, ready when you are.',
                    primaryLabel: 'Explore Home Catalog',
                    onPrimary: () => context.go('/'),
                    secondaryLabel: 'Browse All Categories',
                    onSecondary: () => context.go('/categories'),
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
                            child: Column(
                              children: [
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
                                                item.post.idInt,
                                              );
                                              setState(
                                                () => _continue = [
                                                  for (final e in _continue)
                                                    if (e.post.idInt !=
                                                        item.post.idInt)
                                                      e,
                                                ],
                                              );
                                            },
                                            child: Container(
                                              padding: const EdgeInsets.all(4),
                                              decoration: BoxDecoration(
                                                color: Colors.black.withValues(
                                                  alpha: .6,
                                                ),
                                                shape: BoxShape.circle,
                                              ),
                                              child: const Icon(
                                                Icons.close,
                                                color: Colors.white,
                                                size: 14,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Row(
                                  children: [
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
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                LinearProgressIndicator(
                                  value: item.fraction.clamp(0, 1),
                                  minHeight: 3,
                                  color: AppColors.brand,
                                  backgroundColor: Colors.white.withValues(
                                    alpha: .2,
                                  ),
                                ),
                              ],
                            ),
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
                      color: AppColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
              ],
            ),
          ),
          if (posts.isNotEmpty)
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 120),
              sliver: SliverGrid.builder(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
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
