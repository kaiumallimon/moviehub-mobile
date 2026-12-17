import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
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
  late Future<List<MoviePost>> _future;
  @override
  void initState() {
    super.initState();
    _future = _load();
  }
  Future<List<MoviePost>> _load() async {
    final data = await sl<CircleFtpService>().homePosts();
    final list = data is List ? data : (data is Map ? (data['latestPost'] ?? data['data'] ?? data['posts'] ?? []) : []);
    return [for (final e in list as List) if (e is Map) MoviePost.fromJson(Map<String, dynamic>.from(e))];
  }
  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<MoviePost>>(
      future: _future,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator(color: AppColors.brand));
        }
        if (snap.hasError) {
          return Center(child: Padding(padding: const EdgeInsets.all(24), child: Text('Could not load home feed.\n${snap.error}', textAlign: TextAlign.center)));
        }
        final posts = snap.data ?? [];
        if (posts.isEmpty) return const Center(child: Text('No titles yet'));
        final hero = posts.first;
        return ListView(
          padding: EdgeInsets.zero,
          children: [
            Stack(
              children: [
                AspectRatio(
                  aspectRatio: 16 / 10,
                  child: hero.backdrop == null && hero.poster == null
                      ? Container(color: AppColors.surfaceElevated)
                      : CachedNetworkImage(imageUrl: hero.backdrop ?? hero.poster!, fit: BoxFit.cover),
                ),
                Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [Colors.transparent, AppColors.background], begin: Alignment.topCenter, end: Alignment.bottomCenter)))),
                Positioned(left: 20, right: 20, bottom: 16, child: Text(hero.title,
                    style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: AppColors.textPrimary))),
              ],
            ),
            const Padding(padding: EdgeInsets.fromLTRB(20, 20, 20, 12),
                child: Text('Trending Now', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800))),
            SizedBox(
              height: 262,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                itemCount: posts.length,
                separatorBuilder: (_, __) => const SizedBox(width: 14),
                itemBuilder: (_, i) => MovieCard(post: posts[i]),
              ),
            ),
            const SizedBox(height: 110),
          ],
        );
      },
    );
  }
}
