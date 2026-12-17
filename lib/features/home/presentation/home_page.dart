import 'package:flutter/cupertino.dart';
import 'widgets/home_shimmer.dart';
import 'dart:async';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../my_list/data/my_list_store.dart';
import '../../../core/di/injection.dart';
import '../../../core/network/circle_ftp_service.dart';
import '../../../core/theme/app_colors.dart';
import '../data/movie_post.dart';
class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}
class _HomePageState extends State<HomePage> {
  late Future<Map<String, List<MoviePost>>> _future;
  Timer? _heroTimer;
  int _heroIndex = 0;
  String? _filter; // null = all, 'series', 'singleVideo', 'hot'
  @override
  void initState() {
    super.initState();
    _future = _load();
    _heroTimer = Timer.periodic(const Duration(seconds: 6), (_) {
      if (mounted) setState(() => _heroIndex++);
    });
  }
  @override
  void dispose() {
    _heroTimer?.cancel();
    super.dispose();
  }
  Future<Map<String, List<MoviePost>>> _load() async {
    final data = await sl<CircleFtpService>().homeSections();
    List<MoviePost> parse(dynamic v) => v is List
        ? [for (final item in v) if (item is Map) MoviePost.fromJson(Map<String, dynamic>.from(item))]
        : [];
    final sections = <String, List<MoviePost>>{};
    if (parse(data['latestPost']).isNotEmpty) sections['Latest'] = parse(data['latestPost']);
    for (final sec in (data['categoryPosts'] as List? ?? [])) {
      if (sec is Map) {
        final posts = parse(sec['posts'] ?? sec['data'] ?? sec['items']);
        final name = sec['name']?.toString() ?? 'Category';
        if (posts.isNotEmpty) sections[name] = posts;
      }
    }
    if (parse(data['mostVisitedPosts']).isNotEmpty) sections['Most Visited'] = parse(data['mostVisitedPosts']);
    return sections;
  }
  Widget _rowCard(MoviePost post) {
    return GestureDetector(
      onTap: () => context.push('/details/${post.idInt}', extra: post),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: SizedBox(
          width: 170,
          height: 96,
          child: Stack(fit: StackFit.expand, children: [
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
                  colors: [Colors.transparent, Color(0x990A0B10)],
                  stops: [0.55, 1.0],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
            ),
            Positioned(
              left: 8,
              top: 8,
              child: Image.asset('assets/icon_lg.png',
                  height: 16, width: 16, fit: BoxFit.contain),
            ),
            Positioned(
              left: 8,
              right: 8,
              bottom: 6,
              child: Text(post.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 12, fontWeight: FontWeight.w700)),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _chip(String label, bool selected, VoidCallback onTap,
      {IconData? trailing,
      BorderRadius radius = const BorderRadius.all(Radius.circular(14))}) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Material(
        color: selected
            ? Colors.white
            : Colors.white.withValues(alpha: .14),
        shape: RoundedRectangleBorder(borderRadius: radius),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 13),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Text(label,
                  style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: selected ? Colors.black : Colors.white)),
              if (trailing != null) ...[
                const SizedBox(width: 4),
                Icon(trailing,
                    size: 18,
                    color: selected ? Colors.black : Colors.white),
              ],
            ]),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, List<MoviePost>>>(
      future: _future,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const HomeShimmer();
        }
        if (snap.hasError) {
          return Center(child: Padding(padding: const EdgeInsets.all(24), child: Text('Could not load home feed.\n${snap.error}', textAlign: TextAlign.center)));
        }
        final allSections = snap.data ?? {};
        final sections = <String, List<MoviePost>>{};
        for (final e in allSections.entries) {
          if (_filter == 'hot' &&
              e.key != 'Most Visited' &&
              e.key != 'Latest') {
            continue;
          }
          final posts = (_filter == 'series' || _filter == 'singleVideo')
              ? e.value.where((m) => m.type == _filter).toList()
              : e.value;
          if (posts.isNotEmpty) sections[e.key] = posts;
        }
        final posts = sections.values.isEmpty ? <MoviePost>[] : sections.values.first;
        if (posts.isEmpty) return const Center(child: Text('No titles yet'));
        final featured = posts.take(5).toList();
        final hero = featured[_heroIndex % featured.length];
        return RefreshIndicator(
          color: AppColors.brand,
          backgroundColor: AppColors.surfaceElevated,
          displacement: 90,
          onRefresh: () async {
            setState(() { _future = _load(); _heroIndex = 0; });
            await _future;
          },
          child: ListView(
          padding: EdgeInsets.zero,
          children: [
            const SizedBox(height: 108),
            // Netflix-style filter chips
            SizedBox(
              height: 48,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(16, 0, 32, 0),
                children: [
                  _chip('Shows', _filter == 'series',
                      () => setState(() => _filter =
                          _filter == 'series' ? null : 'series'),
                      radius: const BorderRadius.only(
                          topLeft: Radius.circular(24),
                          bottomLeft: Radius.circular(24),
                          topRight: Radius.circular(14),
                          bottomRight: Radius.circular(14))),
                  _chip('Movies', _filter == 'singleVideo',
                      () => setState(() => _filter =
                          _filter == 'singleVideo' ? null : 'singleVideo')),
                  _chip('New & Hot', _filter == 'hot',
                      () => setState(
                          () => _filter = _filter == 'hot' ? null : 'hot')),
                  _chip('Categories', false,
                      () => context.go('/categories'),
                      trailing: Icons.keyboard_arrow_down,
                      radius: const BorderRadius.only(
                          topRight: Radius.circular(24),
                          bottomRight: Radius.circular(24),
                          topLeft: Radius.circular(14),
                          bottomLeft: Radius.circular(14))),
                ],
              ),
            ),
            const SizedBox(height: 14),
            // Hero as an inset rounded card, Netflix-style
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: SizedBox(
                  height: MediaQuery.sizeOf(context).height * 0.58,
                  width: double.infinity,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 800),
                        child: hero.backdrop == null && hero.poster == null
                            ? Container(
                                key: ValueKey(hero.id),
                                color: AppColors.surfaceElevated)
                            : CachedNetworkImage(
                                key: ValueKey(hero.id),
                                // Portrait key art fits the card shape.
                                imageUrl: hero.poster ?? hero.backdrop!,
                                width: double.infinity,
                                height: double.infinity,
                                fit: BoxFit.cover),
                      ),
                      // Inner bottom fade only, behind title/buttons —
                      // does not blend into the page background.
                      const Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        height: 320,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                Colors.transparent,
                                Color(0x8C000000),
                                Color(0xEB000000)
                              ],
                              stops: [0.0, 0.45, 1.0],
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        left: 14,
                        top: 14,
                        child: Image.asset('assets/icon_lg.png',
                            height: 30, width: 30, fit: BoxFit.contain),
                      ),
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 18,
                        child: Column(children: [
                          Padding(
                            padding:
                                const EdgeInsets.symmetric(horizontal: 24),
                            child: Text(hero.title,
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.bricolageGrotesque(
                                    fontSize: 34,
                                    fontWeight: FontWeight.w800,
                                    height: 1.05,
                                    color: AppColors.textPrimary,
                                    shadows: [
                                      Shadow(
                                          color: Colors.black87,
                                          blurRadius: 16)
                                    ])),
                          ),
                          if ([hero.year, hero.type, hero.quality, hero.watchTime]
                              .any((e) => e != null && e.isNotEmpty)) ...[
                            const SizedBox(height: 8),
                            Text(
                                [hero.year, hero.type, hero.quality, hero.watchTime]
                                    .whereType<String>()
                                    .where((e) => e.isNotEmpty)
                                    .join('  •  '),
                                style: const TextStyle(
                                    fontSize: 13,
                                    color: AppColors.textSecondary)),
                          ],
                          const SizedBox(height: 14),
                          Padding(
                            padding:
                                const EdgeInsets.symmetric(horizontal: 20),
                            child: Row(children: [
                              Expanded(
                                child: FilledButton.icon(
                                  onPressed: () => context.push(
                                      '/details/${hero.idInt}',
                                      extra: hero),
                                  style: FilledButton.styleFrom(
                                      backgroundColor: AppColors.brand,
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 13),
                                      shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(8))),
                                  icon: const Icon(Icons.info_outline,
                                      size: 22),
                                  label: const Text('Info',
                                      style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w700)),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: FilledButton.icon(
                                  onPressed: () async {
                                    await sl<MyListStore>().toggle(hero);
                                    if (mounted) setState(() {});
                                  },
                                  style: FilledButton.styleFrom(
                                      backgroundColor:
                                          Colors.white.withValues(alpha: .22),
                                      foregroundColor: Colors.white,
                                      shadowColor: Colors.transparent,
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 13),
                                      shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(8))),
                                  icon: Icon(
                                      sl<MyListStore>()
                                              .contains(hero.idInt)
                                          ? Icons.check
                                          : Icons.add,
                                      size: 22),
                                  label: const Text('My List',
                                      style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w700)),
                                ),
                              ),
                            ]),
                          ),
                          const SizedBox(height: 10),
                          Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                for (var i = 0; i < featured.length; i++)
                                  AnimatedContainer(
                                    duration:
                                        const Duration(milliseconds: 300),
                                    margin: const EdgeInsets.symmetric(
                                        horizontal: 3),
                                    width:
                                        i == _heroIndex % featured.length
                                            ? 18
                                            : 6,
                                    height: 6,
                                    decoration: BoxDecoration(
                                      color:
                                          i == _heroIndex % featured.length
                                              ? AppColors.brand
                                              : Colors.white
                                                  .withValues(alpha: .35),
                                      borderRadius:
                                          BorderRadius.circular(24),
                                    ),
                                  ),
                              ]),
                        ]),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            for (final section in sections.entries) ...[
              Padding(
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
                  child: Text(section.key,
                      style: GoogleFonts.bricolageGrotesque(
                          fontSize: 19, fontWeight: FontWeight.w700))),
              SizedBox(
                height: 96,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  itemCount: section.value.length,
                  itemBuilder: (_, i) => Padding(
                    padding: EdgeInsets.only(
                        right: i == section.value.length - 1 ? 0 : 8),
                    child: _rowCard(section.value[i]),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 110),
          ],
          ),
        );
      },
    );
  }
}

