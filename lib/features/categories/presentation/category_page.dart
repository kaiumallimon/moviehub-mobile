import 'package:flutter/material.dart';
import '../../../core/di/injection.dart';
import '../../../core/network/circle_ftp_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_loader.dart';
import '../../../core/widgets/glass_app_bar.dart';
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
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: GlassAppBar(title: widget.name),
      body: _loading && _posts.isEmpty
          ? const Center(child: AppLoader())
          : NotificationListener<ScrollNotification>(
              onNotification: (n) {
                if (n.metrics.pixels > n.metrics.maxScrollExtent - 600) _loadMore();
                return false;
              },
              child: GridView.builder(
                padding: const EdgeInsets.fromLTRB(20, 132, 20, 40),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3, crossAxisSpacing: 8, mainAxisSpacing: 8, childAspectRatio: 2 / 3),
                itemCount: _posts.length + (_hasMore ? 1 : 0),
                itemBuilder: (_, i) => i >= _posts.length
                    ? const Center(child: AppLoader())
                    : MovieCard(post: _posts[i], width: double.infinity),
              ),
            ),
    );
  }
}
