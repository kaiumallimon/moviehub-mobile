import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/di/injection.dart';
import '../../../core/network/circle_ftp_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_loader.dart';
import '../data/movie_category.dart';
const _excludedIds = {10, 11, 12, 13, 14, 15, 36, 85, 250};
class CategoriesPage extends StatefulWidget {
  const CategoriesPage({super.key});
  @override
  State<CategoriesPage> createState() => _CategoriesPageState();
}
class _CategoriesPageState extends State<CategoriesPage> {
  late Future<List<MovieCategory>> _future;
  @override
  void initState() { super.initState(); _future = _load(); }
  Future<List<MovieCategory>> _load() async {
    final data = await sl<CircleFtpService>().categories();
    final list = data is List ? data : (data is Map ? (data['data'] ?? data['categories'] ?? []) : []);
    return [
      for (final item in list as List)
        if (item is Map) MovieCategory.fromJson(Map<String, dynamic>.from(item)),
    ].where((c) => !_excludedIds.contains(c.id)).toList();
  }
  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<MovieCategory>>(
      future: _future,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Center(child: AppLoader());
        }
        if (snap.hasError) return Center(child: Text('Could not load categories.\n${snap.error}', textAlign: TextAlign.center));
        final cats = snap.data ?? [];
        return RefreshIndicator(
          color: AppColors.brand,
          backgroundColor: AppColors.surfaceElevated,
          displacement: 90,
          onRefresh: () async { setState(() => _future = _load()); await _future; },
          child: GridView.builder(
            padding: const EdgeInsets.fromLTRB(20, 110, 20, 120),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2, crossAxisSpacing: 12, mainAxisSpacing: 12, childAspectRatio: 1.9),
            itemCount: cats.length,
            itemBuilder: (_, i) => Material(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => context.push('/category/${cats[i].id}?name=${Uri.encodeComponent(cats[i].name)}'),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, mainAxisSize: MainAxisSize.min, children: [
                    Text(cats[i].name, maxLines: 2, overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                    if (cats[i].type != null) ...[
                      const SizedBox(height: 4),
                      Text(cats[i].type!, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                    ],
                  ]),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
