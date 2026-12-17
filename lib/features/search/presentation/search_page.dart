import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/di/injection.dart';
import '../../../core/network/circle_ftp_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_loader.dart';
import '../../home/data/movie_post.dart';
import '../../home/presentation/widgets/movie_card.dart';
class SearchPage extends StatefulWidget {
  const SearchPage({super.key});
  @override
  State<SearchPage> createState() => _SearchPageState();
}
class _SearchPageState extends State<SearchPage> {
  final _controller = TextEditingController();
  Timer? _debounce;
  List<MoviePost> _results = [];
  bool _loading = false;
  bool _searched = false;
  @override
  void dispose() { _debounce?.cancel(); _controller.dispose(); super.dispose(); }
  void _onChanged(String q) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 450), () => _search(q.trim()));
  }
  Future<void> _search(String q) async {
    if (q.isEmpty) { setState(() { _results = []; _searched = false; }); return; }
    setState(() => _loading = true);
    final data = await sl<CircleFtpService>().search(q);
    final list = data is List ? data : (data is Map ? (data['data'] ?? data['posts'] ?? []) : []);
    if (!mounted) return;
    setState(() {
      _results = [
        for (final item in list as List)
          if (item is Map) MoviePost.fromJson(Map<String, dynamic>.from(item)),
      ];
      _loading = false;
      _searched = true;
    });
  }
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 132, 20, 0),
      child: Column(children: [
        TextField(
          controller: _controller,
          onChanged: _onChanged,
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            hintText: 'Search movies & shows',
            prefixIcon: const Icon(Icons.search),
            filled: true,
            fillColor: AppColors.surface,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
          ),
        ),
        const SizedBox(height: 16),
        Expanded(
          child: _loading
              ? const Center(child: AppLoader())
              : !_searched
                  ? const Center(child: Text('Search Circle FTP titles', style: TextStyle(color: AppColors.textSecondary)))
                  : _results.isEmpty
                      ? const Center(child: Text('No results', style: TextStyle(color: AppColors.textSecondary)))
                      : GridView.builder(
                          padding: const EdgeInsets.only(bottom: 120),
                          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 3, crossAxisSpacing: 8, mainAxisSpacing: 8, childAspectRatio: 2 / 3),
                          itemCount: _results.length,
                          itemBuilder: (_, i) => MovieCard(post: _results[i], width: double.infinity, onTap: () => context.push('/search/details/${_results[i].idInt}', extra: _results[i])),
                        ),
        ),
      ]),
    );
  }
}
