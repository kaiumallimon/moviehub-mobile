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
import 'widgets/movie_card.dart';
class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}
class _HomePageState extends State<HomePage> {
  late Future<Map<String, List<MoviePost>>> _future;
  Timer? _heroTimer;
  int _heroIndex = 0;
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
        final sections = snap.data ?? {};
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
            Stack(
              children: [
                SizedBox(
                  height: MediaQuery.sizeOf(context).height * 0.80,
                  width: double.infinity,
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 800),
                    child: hero.backdrop == null && hero.poster == null
                        ? Container(key: ValueKey(hero.id), color: AppColors.surfaceElevated)
                        : CachedNetworkImage(key: ValueKey(hero.id), imageUrl: hero.backdrop ?? hero.poster!, fit: BoxFit.cover),
                  ),
                ),
                Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [AppColors.background, AppColors.background.withValues(alpha: .65), Colors.transparent, Colors.transparent, AppColors.background.withValues(alpha: .75), AppColors.background],
                    stops: const [0.0, 0.14, 0.32, 0.55, 0.82, 1.0],
                    begin: Alignment.topCenter, end: Alignment.bottomCenter)))),
                Positioned(
                  left: 0, right: 0, bottom: 0, height: 360,
                  child: DecoratedBox(decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Colors.transparent, AppColors.background.withValues(alpha: .55), AppColors.background.withValues(alpha: .92), AppColors.background],
                      stops: const [0.0, 0.42, 0.78, 1.0],
                      begin: Alignment.topCenter, end: Alignment.bottomCenter))),
                ),
                Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [AppColors.background.withValues(alpha: .55), Colors.transparent, Colors.transparent, AppColors.background.withValues(alpha: .55)],
                    stops: const [0.0, 0.18, 0.82, 1.0],
                    begin: Alignment.centerLeft, end: Alignment.centerRight)))),
                Positioned(
                  left: 0, right: 0, bottom: 28,
                  child: Column(children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 32),
                      child: Text(hero.title, textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.bricolageGrotesque(fontSize: 40, fontWeight: FontWeight.w800, height: 1.05, color: AppColors.textPrimary,
                              shadows: [Shadow(color: Colors.black87, blurRadius: 16)])),
                    ),
                    if (hero.year != null || hero.type != null) ...[
                      const SizedBox(height: 10),
                      Text([hero.year, hero.type].whereType<String>().join('  •  '),
                          style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                    ],
                    const SizedBox(height: 18),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Column(children: [
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            onPressed: () => context.push('/details/${hero.idInt}', extra: hero),
                            style: FilledButton.styleFrom(backgroundColor: AppColors.brand, foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(vertical: 14),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999))),
                            icon: const Icon(Icons.info_outline, size: 24),
                            label: const Text('Info', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                          ),
                        ),
                        const SizedBox(height: 6),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            onPressed: () async {
                              await sl<MyListStore>().toggle(hero);
                              if (mounted) setState(() {});
                            },
                            style: FilledButton.styleFrom(backgroundColor: Colors.transparent, foregroundColor: Colors.white, shadowColor: Colors.transparent,
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999))),
                            icon: Icon(sl<MyListStore>().contains(hero.idInt) ? Icons.check : Icons.add, size: 24),
                            label: const Text('My List', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                          ),
                        ),
                      ]),
                    ),
                    const SizedBox(height: 16),
                    Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      for (var i = 0; i < featured.length; i++)
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          margin: const EdgeInsets.symmetric(horizontal: 3),
                          width: i == _heroIndex % featured.length ? 18 : 6,
                          height: 6,
                          decoration: BoxDecoration(
                            color: i == _heroIndex % featured.length ? AppColors.brand : Colors.white.withValues(alpha: .35),
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                    ]),
                  ]),
                ),
              ],
            ),
            for (final section in sections.entries) ...[
              Padding(padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
                  child: Text(section.key, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800))),
              SizedBox(
                height: 165,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  itemCount: section.value.length,
                  itemBuilder: (_, i) => Padding(
                    padding: EdgeInsets.only(right: i == section.value.length - 1 ? 0 : 8),
                    child: MovieCard(post: section.value[i], onTap: () => context.push('/details/${section.value[i].idInt}', extra: section.value[i])),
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

