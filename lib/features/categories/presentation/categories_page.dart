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
          onRefresh: () async { setState(() { _future = _load(); }); await _future; },
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 110, 20, 120),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (int col = 0; col < 2; col++) ...[
                  if (col == 1) const SizedBox(width: 12),
                  Expanded(
                    child: Column(children: [
                      for (int i = col; i < cats.length; i += 2)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: SizedBox(
                            height: const [120.0, 84.0, 104.0, 76.0, 112.0, 92.0][i % 6],
                            width: double.infinity,
                            child: Material(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(14),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(14),
                                onTap: () => context.push('/category/${cats[i].id}?name=${Uri.encodeComponent(cats[i].name)}'),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                                  child: Align(
                                    alignment: Alignment.centerLeft,
                                    child: Text(cats[i].name, maxLines: 2, overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ]),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
