import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/di/injection.dart';
import '../../../core/network/circle_ftp_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/poster_shimmer.dart';
import '../../home/data/movie_post.dart';
import '../../home/presentation/widgets/movie_card.dart';
class CategoryPage extends StatefulWidget {
  const CategoryPage({super.key, required this.id, required this.name});
  final int id;
  final String name;
  @override
  State<CategoryPage> createState() => _CategoryPageState();
}
class _CategoryPageState extends State<CategoryPage> {
  final _posts = <MoviePost>[];
  int _page = 1;
  bool _loading = true;
  bool _hasMore = true;
  @override
  void initState() { super.initState(); _loadMore(); }
  Future<void> _loadMore() async {
    if (!_hasMore) return;
    final data = await sl<CircleFtpService>().categoryPosts(widget.id, page: _page);
    final list = data is List ? data : (data is Map ? (data['data'] ?? data['posts'] ?? []) : []);
    final parsed = [
      for (final item in list as List)
        if (item is Map) MoviePost.fromJson(Map<String, dynamic>.from(item)),
    ];
    if (!mounted) return;
    setState(() {
      _posts.addAll(parsed);
      _loading = false;
      _hasMore = parsed.length >= 20;
      _page++;
    });
  }
  Future<void> _refresh() async {
    setState(() {
      _posts.clear();
      _page = 1;
      _hasMore = true;
      _loading = true;
    });
    await _loadMore();
  }
  @override
  Widget build(BuildContext context) {
    return _loading && _posts.isEmpty
          ? const PosterGridShimmer()
          : NotificationListener<ScrollNotification>(
              onNotification: (n) {
                if (n.metrics.pixels > n.metrics.maxScrollExtent - 600) _loadMore();
                return false;
              },
              child: RefreshIndicator(
                color: AppColors.brand,
                backgroundColor: AppColors.surfaceElevated,
                displacement: 140,
                onRefresh: _refresh,
                child: GridView.builder(
                padding: const EdgeInsets.fromLTRB(20, 132, 20, 40),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3, crossAxisSpacing: 8, mainAxisSpacing: 8, childAspectRatio: 2 / 3),
                itemCount: _posts.length + (_hasMore ? 6 : 0),
                itemBuilder: (_, i) => i >= _posts.length
                    ? const PosterShimmer()
                    : MovieCard(post: _posts[i], width: double.infinity, onTap: () => context.push('/categories/details/${_posts[i].idInt}', extra: _posts[i])),
                ),
              ),
            );
  }
}
