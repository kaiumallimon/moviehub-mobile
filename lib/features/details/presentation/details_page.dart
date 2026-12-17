import 'dart:convert';
import 'dart:ui';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shimmer/shimmer.dart';

import '../../../core/di/injection.dart';
import '../../../core/network/circle_ftp_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_bar_title.dart';
import '../../home/data/movie_post.dart';
import '../../home/presentation/widgets/movie_card.dart';
import '../../my_list/data/my_list_store.dart';
import '../../player/presentation/player_page.dart';
import '../data/post_details.dart';
import '../../../core/widgets/app_snack_bar.dart';
import '../../../core/widgets/app_haptics.dart';
import '../../downloads/data/download_service.dart';

/// Movie / series details: backdrop with play button, overlapping poster,
/// meta pills, expandable synopsis, numbered episodes, similar grid.
class DetailsPage extends StatefulWidget {
  const DetailsPage({super.key, required this.id, this.initial});
  final int id;
  final MoviePost? initial;
  @override
  State<DetailsPage> createState() => _DetailsPageState();
}

class _DetailsPageState extends State<DetailsPage> {
  PostDetails? _details;
  String? _rawDetailsJson;
  bool _loading = true;
  bool _failed = false;
  bool _expanded = false;
  int _seasonIndex = 0;
  List<EpisodeItem> _currentEpisodes = const [];
  List<MoviePost> _similar = const [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) appBarTitle.value = widget.initial?.title;
    });
    _load();
  }

  @override
  void dispose() {
    final title = widget.initial?.title;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (appBarTitle.value == title) appBarTitle.value = null;
    });
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      final data = await sl<CircleFtpService>().postDetails(widget.id);
      if (!mounted) return;
      if (data is Map) {
        _details = PostDetails.fromJson(Map<String, dynamic>.from(data));
        _rawDetailsJson = jsonEncode(data);
        // Keep offline snapshots fresh for anything already downloaded.
        DownloadService.instance.attachDetails(widget.id, _rawDetailsJson!);
      }
      setState(() => _loading = false);
      if (_details != null) appBarTitle.value = _details!.post.title;
      _loadSimilar();
    } catch (_) {
      if (!mounted) return;
      // Offline: fall back to the snapshot stored with a download.
      final snapshot = DownloadService.instance.detailsSnapshotFor(widget.id);
      if (snapshot != null) {
        try {
          final data = jsonDecode(snapshot);
          if (data is Map) {
            _details = PostDetails.fromJson(Map<String, dynamic>.from(data));
            _rawDetailsJson = snapshot;
          }
        } catch (_) {}
      }
      setState(() {
        _loading = false;
        _failed = _details == null;
      });
      if (_details != null) appBarTitle.value = _details!.post.title;
    }
  }

  /// Desktop gets More Like This from the first category's posts.
  Future<void> _loadSimilar() async {
    final details = _details;
    if (details == null) return;
    if (details.similar.isNotEmpty) {
      setState(() => _similar = details.similar);
      return;
    }
    if (details.categories.isEmpty || details.categories.first.id == 0) {
      return;
    }
    try {
      final data = await sl<CircleFtpService>().categoryPosts(
        details.categories.first.id,
        page: 1,
        limit: 13,
      );
      final raw = data is Map ? (data['posts'] ?? data['data']) : data;
      if (!mounted || raw is! List) return;
      setState(() {
        _similar = [
          for (final item in raw)
            if (item is Map)
              MoviePost.fromJson(Map<String, dynamic>.from(item)),
        ].where((m) => m.idInt != widget.id).take(12).toList();
      });
    } catch (_) {
      // Similar is optional; keep the page as-is.
    }
  }

  @override
  Widget build(BuildContext context) {
    final post = _details?.post ?? widget.initial;
    if (post == null) {
      return _loading ? const _DetailsShimmer() : _errorState();
    }
    final store = sl<MyListStore>();
    final inList = store.contains(post.idInt);
    final progress = store.progress(post.idInt);
    final seasons = _details?.seasons ?? const <SeasonItem>[];
    final episodes = seasons.isNotEmpty
        ? seasons[_seasonIndex.clamp(0, seasons.length - 1)].episodes
        : (_details?.episodes ?? const <EpisodeItem>[]);
    final similar = _similar;

    _currentEpisodes = episodes;
    return RefreshIndicator(
      color: AppColors.brand,
      backgroundColor: AppColors.surfaceElevated,
      displacement: 110,
      onRefresh: _load,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        slivers: [
          SliverToBoxAdapter(child: _hero(context, post)),
          SliverToBoxAdapter(child: _header(post)),
          SliverToBoxAdapter(child: _actions(post, store, inList, progress)),
          if (_loading && _details == null)
            const SliverToBoxAdapter(child: _BodyShimmer())
          else ...[
            if (_failed && _details == null)
              SliverToBoxAdapter(child: _errorState(compact: true)),
            if (_details?.description?.isNotEmpty ?? false)
              SliverToBoxAdapter(child: _synopsis(_details!.description!)),
            if (_details?.categories.isNotEmpty ?? false)
              SliverToBoxAdapter(child: _categories(_details!.categories)),
            if ((_details?.tags.isNotEmpty ?? false) ||
                _details?.createdAt != null ||
                (post.fullTitle != null && post.fullTitle != post.title))
              SliverToBoxAdapter(child: _info(post)),
          ],
          if (episodes.isNotEmpty) ...[
            SliverToBoxAdapter(
              child: _sectionTitle(
                episodes.length == 1 && seasons.isEmpty ? 'Watch' : 'Episodes',
                trailing: episodes.length > 1 ? '${episodes.length}' : null,
              ),
            ),
            if (seasons.length > 1)
              SliverToBoxAdapter(child: _seasonSelector(seasons)),
            SliverList.builder(
              itemCount: episodes.length,
              itemBuilder: (_, i) => _episodeRow(post, episodes[i], i),
            ),
          ],
          if (similar.isNotEmpty) ...[
            SliverToBoxAdapter(child: _sectionTitle('More Like This')),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              sliver: SliverGrid.builder(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  crossAxisSpacing: 8,
                  mainAxisSpacing: 8,
                  childAspectRatio: 2 / 3,
                ),
                itemCount: similar.length,
                itemBuilder: (_, i) => MovieCard(
                  post: similar[i],
                  width: double.infinity,
                  onTap: () {
                    // Replace the current details id, keeping the branch
                    // prefix ('' home, '/categories', '/search', '/my-list').
                    final segments = GoRouterState.of(context).uri.pathSegments
                        .where((s) => s.isNotEmpty)
                        .toList();
                    final detailsAt = segments.lastIndexOf('details');
                    final prefix = detailsAt <= 0
                        ? ''
                        : '/${segments.sublist(0, detailsAt).join('/')}';
                    context.push(
                      '$prefix/details/${similar[i].idInt}',
                      extra: similar[i],
                    );
                  },
                ),
              ),
            ),
          ],
          const SliverToBoxAdapter(child: SizedBox(height: 120)),
        ],
      ),
    );
  }

  bool _isSeries(MoviePost post) =>
      post.type == 'series' || (_details?.seasons.isNotEmpty ?? false);

  Future<void> _download(MoviePost post, {int index = 0}) async {
    AppHaptics.medium();
    if (_currentEpisodes.isEmpty ||
        _currentEpisodes[index].link.trim().isEmpty) {
      showAppSnackBar(context, 'This episode is not available yet');
      return;
    }
    final episode = _currentEpisodes[index];
    await DownloadService.instance.start(
      postId: post.idInt,
      title: post.title,
      url: episode.link,
      poster: post.poster ?? post.backdrop,
      episodeTitle: _isSeries(post) ? episode.title : null,
      detailsJson: _rawDetailsJson,
    );
    if (mounted) showAppSnackBar(context, 'Download started');
  }

  Future<void> _play(MoviePost post, {int index = 0}) async {
    AppHaptics.medium();
    if (_currentEpisodes.isEmpty ||
        _currentEpisodes[index].link.trim().isEmpty) {
      showAppSnackBar(context, 'This episode is not available yet');
      return;
    }
    // Prefer the downloaded local file over streaming, per episode.
    final episodes = <EpisodeItem>[];
    for (final episode in _currentEpisodes) {
      var link = episode.link;
      for (final record in DownloadService.instance.records.value) {
        if (record.url == episode.link && record.isComplete) {
          final file = await DownloadService.instance.fileFor(record);
          if (await file.exists() && await file.length() > 0) {
            link = file.path;
          }
          break;
        }
      }
      episodes.add(EpisodeItem(title: episode.title, link: link));
    }
    if (!mounted) return;
    context.push(
      '/player',
      extra: PlayerArgs(
        title: post.title,
        url: episodes[index].link,
        postId: post.idInt,
        episodes: episodes,
        episodeIndex: index,
      ),
    );
  }

  Widget _hero(BuildContext context, MoviePost post) {
    final height = MediaQuery.sizeOf(context).height * .44;
    return SizedBox(
      height: height,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (post.backdrop != null || post.poster != null)
            CachedNetworkImage(
              imageUrl: post.backdrop ?? post.poster!,
              fit: BoxFit.cover,
              placeholder: (_, __) =>
                  Container(color: AppColors.surfaceElevated),
              errorWidget: (_, __, ___) =>
                  Container(color: AppColors.surfaceElevated),
            )
          else
            Container(color: AppColors.surfaceElevated),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x990A0B10),
                  Colors.transparent,
                  Colors.transparent,
                  AppColors.background,
                ],
                stops: [0.0, .28, .55, 1.0],
              ),
            ),
          ),
          if (!_isSeries(post))
            Center(
              child: ClipOval(
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                  child: Material(
                    color: AppColors.brand.withValues(alpha: .92),
                    shape: CircleBorder(
                      side: BorderSide(
                        color: Colors.white.withValues(alpha: .25),
                      ),
                    ),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () => _play(post),
                      child: const SizedBox(
                        width: 72,
                        height: 72,
                        child: Icon(
                          FluentIcons.play_24_filled,
                          size: 30,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _header(MoviePost post) {
    final typeLabel = post.type == 'singleVideo'
        ? 'Movie'
        : post.type == 'series'
        ? 'Series'
        : post.type;
    final metaLine = [
      post.year,
      post.watchTime,
      typeLabel,
      if (post.rating?.isNotEmpty ?? false) '★ ${post.rating}',
    ].whereType<String>().where((e) => e.isNotEmpty).join('  •  ');
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              boxShadow: const [
                BoxShadow(
                  color: Colors.black54,
                  blurRadius: 24,
                  offset: Offset(0, 10),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                width: 96,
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
                        ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    post.title,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'BricolageGrotesque',
                      fontSize: 30,
                      fontWeight: FontWeight.w800,
                      height: 1.05,
                    ),
                  ),
                  if (metaLine.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      metaLine,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                  if (post.quality?.isNotEmpty ?? false) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: .08),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        post.quality!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      if (post.viewCount != null && post.viewCount! > 0) ...[
                        const Icon(
                          Icons.visibility_outlined,
                          size: 15,
                          color: Color(0xFF22D3EE),
                        ),
                        const SizedBox(width: 5),
                        Text(
                          '${_compact(post.viewCount!)} views',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF22D3EE),
                          ),
                        ),
                        const SizedBox(width: 14),
                      ],
                      Container(
                        width: 7,
                        height: 7,
                        decoration: const BoxDecoration(
                          color: Color(0xFF34D399),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      const Text(
                        'Stream Ready',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF34D399),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _episodeDownloadAction(MoviePost post, int index) {
    final url = _currentEpisodes[index].link;
    return ValueListenableBuilder(
      valueListenable: DownloadService.instance.records,
      builder: (context, records, _) {
        DownloadRecord? record;
        for (final r in records) {
          if (r.url == url && r.status != 'canceled') record = r;
        }
        if (record != null && record.isActive) {
          return IconButton(
            tooltip: 'Pause ${(record.progress * 100).round()}%',
            onPressed: () => DownloadService.instance.pause(record!),
            icon: const Icon(
              FluentIcons.pause_24_filled,
              size: 22,
              color: AppColors.brand,
            ),
          );
        }
        if (record != null && record.isPaused) {
          return IconButton(
            tooltip: 'Resume ${(record.progress * 100).round()}%',
            onPressed: () => DownloadService.instance.resume(record!),
            icon: const Icon(
              FluentIcons.play_24_filled,
              size: 22,
              color: AppColors.brand,
            ),
          );
        }
        if (record != null && record.isComplete) {
          return IconButton(
            tooltip: 'Downloaded',
            onPressed: () => context.push('/downloads'),
            icon: const Icon(
              FluentIcons.checkmark_24_filled,
              size: 22,
              color: AppColors.brand,
            ),
          );
        }
        return IconButton(
          onPressed: () => _download(post, index: index),
          icon: const Icon(
            FluentIcons.arrow_download_24_regular,
            size: 22,
            color: AppColors.textPrimary,
          ),
        );
      },
    );
  }

  Widget _downloadAction(MoviePost post) {
    final url = _currentEpisodes.isEmpty ? '' : _currentEpisodes.first.link;
    return ValueListenableBuilder(
      valueListenable: DownloadService.instance.records,
      builder: (context, records, _) {
        DownloadRecord? record;
        for (final r in records) {
          if (r.url == url && r.status != 'canceled') record = r;
        }
        final style = OutlinedButton.styleFrom(
          foregroundColor: Colors.white,
          side: BorderSide.none,
          backgroundColor: Colors.transparent,
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
          padding: const EdgeInsets.symmetric(vertical: 13),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(999),
          ),
        );
        if (record != null && record.isActive) {
          return OutlinedButton.icon(
            onPressed: () => DownloadService.instance.pause(record!),
            icon: const Icon(
              FluentIcons.pause_24_filled,
              size: 18,
              color: Colors.white,
            ),
            label: Text('Pause ${(record.progress * 100).round()}%'),
            style: style,
          );
        }
        if (record != null && record.isPaused) {
          return OutlinedButton.icon(
            onPressed: () => DownloadService.instance.resume(record!),
            icon: const Icon(
              FluentIcons.play_24_filled,
              size: 18,
              color: Colors.white,
            ),
            label: Text('Resume ${(record.progress * 100).round()}%'),
            style: style,
          );
        }
        if (record != null && record.isComplete) {
          return OutlinedButton.icon(
            onPressed: () => context.push('/downloads'),
            icon: const Icon(
              FluentIcons.checkmark_24_filled,
              size: 18,
              color: AppColors.brand,
            ),
            label: const Text('Downloaded'),
            style: style,
          );
        }
        return OutlinedButton.icon(
          onPressed: () => _download(post),
          icon: const Icon(
            FluentIcons.arrow_download_24_regular,
            size: 18,
            color: Colors.white,
          ),
          label: const Text('Download'),
          style: style,
        );
      },
    );
  }

  Widget _actions(
    MoviePost post,
    MyListStore store,
    bool inList,
    ({int seconds, int total})? progress,
  ) {
    final hasProgress = progress != null && progress.total > 0;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
      child: Column(
        children: [
          if (!_isSeries(post)) ...[
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () => _play(post),
                icon: const Icon(FluentIcons.play_24_filled, size: 20),
                label: Text(hasProgress ? 'Resume' : 'Play'),
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: Colors.black,
                  textStyle: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
            ),
            if (hasProgress && !_isSeries(post)) ...[
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: (progress.seconds / progress.total).clamp(0.0, 1.0),
                  minHeight: 4,
                  backgroundColor: AppColors.surfaceElevated,
                  color: AppColors.brand,
                ),
              ),
            ],
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              if (!_isSeries(post)) ...[
                Expanded(child: _downloadAction(post)),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () async {
                    await store.toggle(post);
                    if (mounted) setState(() {});
                  },
                  icon: Icon(
                    inList
                        ? FluentIcons.checkmark_24_filled
                        : FluentIcons.add_24_filled,
                    size: 18,
                    color: inList ? AppColors.brand : Colors.white,
                  ),
                  label: Text(inList ? 'In My List' : 'My List'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: BorderSide.none,
                    backgroundColor: Colors.transparent,
                    textStyle: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _synopsis(String text) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AnimatedSize(
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: Text(
              text,
              maxLines: _expanded ? null : 3,
              overflow: _expanded ? null : TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 14,
                height: 1.55,
              ),
            ),
          ),
          if (text.length > 160)
            GestureDetector(
              onTap: () => setState(() => _expanded = !_expanded),
              child: Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _expanded ? 'Show less' : 'Read more',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Icon(
                      _expanded
                          ? Icons.keyboard_arrow_up
                          : Icons.keyboard_arrow_down,
                      size: 18,
                      color: Colors.white,
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _categories(List<CategoryRef> categories) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'CATEGORIES & GENRES',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final cat in categories)
                Material(
                  color: AppColors.surfaceElevated,
                  borderRadius: BorderRadius.circular(999),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(999),
                    onTap: cat.id == 0
                        ? null
                        : () => context.push(
                            '/categories/${cat.id}?name=${Uri.encodeComponent(cat.name)}',
                          ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      child: Text(
                        cat.name,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _info(MoviePost post) {
    final details = _details!;
    final rows = <(String, String)>[
      if (post.fullTitle != null && post.fullTitle != post.title)
        ('Release title', post.fullTitle!),
      if (details.tags.isNotEmpty) ('Tags', details.tags.join(', ')),
      if (details.createdAt != null)
        ('Added', details.createdAt!.split('T').first),
    ];
    if (rows.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          children: [
            for (var i = 0; i < rows.length; i++) ...[
              if (i > 0) const Divider(height: 24, color: AppColors.border),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 104,
                    child: Text(
                      rows[i].$1,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      rows[i].$2,
                      style: const TextStyle(fontSize: 13, height: 1.4),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _seasonSelector(List<SeasonItem> seasons) {
    final current = seasons[_seasonIndex.clamp(0, seasons.length - 1)];
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 6),
      child: Align(
        alignment: Alignment.centerLeft,
        child: PopupMenuButton<int>(
          color: AppColors.surfaceElevated,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          onSelected: (i) => setState(() => _seasonIndex = i),
          itemBuilder: (_) => [
            for (var i = 0; i < seasons.length; i++)
              PopupMenuItem(
                value: i,
                child: Text(
                  '${seasons[i].name}  ·  ${seasons[i].episodes.length} episodes',
                  style: TextStyle(
                    fontWeight: i == _seasonIndex
                        ? FontWeight.w800
                        : FontWeight.w500,
                    color: i == _seasonIndex
                        ? Colors.white
                        : AppColors.textSecondary,
                  ),
                ),
              ),
          ],
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: .12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  current.name,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(Icons.keyboard_arrow_down, size: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _compact(int value) {
    if (value >= 1000000) {
      return '${(value / 1000000).toStringAsFixed(1)}M';
    }
    if (value >= 1000) return '${(value / 1000).toStringAsFixed(1)}K';
    return '$value';
  }

  Widget _sectionTitle(String title, {String? trailing}) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 30, 20, 14),
      child: Row(
        children: [
          Container(
            width: 3,
            height: 20,
            decoration: BoxDecoration(
              color: AppColors.brand,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 10),
          Text(
            title,
            style: TextStyle(
              fontFamily: 'BricolageGrotesque',
              fontSize: 20,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: 8),
            Text(
              trailing,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _episodeRow(MoviePost post, EpisodeItem episode, int index) {
    return InkWell(
      onTap: () => _play(post, index: index),
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
        decoration: const BoxDecoration(
          border: Border(
            bottom: BorderSide(color: AppColors.border, width: .6),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            SizedBox(
              width: 24,
              child: Text(
                '${index + 1}',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
            const SizedBox(width: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: SizedBox(
                width: 122,
                height: 69,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (post.backdrop != null || post.poster != null)
                      CachedNetworkImage(
                        imageUrl: post.backdrop ?? post.poster!,
                        fit: BoxFit.cover,
                      )
                    else
                      Container(color: AppColors.surfaceElevated),
                    Container(color: Colors.black.withValues(alpha: .30)),
                    Center(
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 1.6),
                          color: Colors.black.withValues(alpha: .35),
                        ),
                        child: const Icon(
                          FluentIcons.play_24_filled,
                          color: Colors.white,
                          size: 16,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    episode.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Episode ${index + 1}',
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            _episodeDownloadAction(post, index),
          ],
        ),
      ),
    );
  }

  Widget _errorState({bool compact = false}) {
    return Padding(
      padding: EdgeInsets.fromLTRB(24, compact ? 28 : 140, 24, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Could not load details',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: _load,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.brand,
              foregroundColor: Colors.white,
            ),
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }
}

class _DetailsShimmer extends StatelessWidget {
  const _DetailsShimmer();
  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: AppColors.surface,
      highlightColor: AppColors.surfaceElevated,
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        children: [
          Container(
            height: MediaQuery.sizeOf(context).height * .44,
            color: AppColors.surface,
          ),
          const SizedBox(height: 24),
          for (final width in [220.0, 160.0, 280.0])
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  width: width,
                  height: 16,
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _BodyShimmer extends StatelessWidget {
  const _BodyShimmer();
  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: AppColors.surface,
      highlightColor: AppColors.surfaceElevated,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final width in [320.0, 280.0, 200.0])
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Container(
                  width: width,
                  height: 14,
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
