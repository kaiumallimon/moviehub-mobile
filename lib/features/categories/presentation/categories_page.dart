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
            padding: const EdgeInsets.fromLTRB(20, 132, 20, 120),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (int col = 0; col < 2; col++) ...[
                  if (col == 1) const SizedBox(width: 12),
                  Expanded(
                    child: Column(children: [
                      if (col == 0)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: SizedBox(
                            height: 118,
                            width: double.infinity,
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
                              Text('Browse', style: TextStyle(fontFamily: 'BricolageGrotesque', fontSize: 32, fontWeight: FontWeight.w800, height: 1.0)),
                              Text('Categories', style: TextStyle(fontFamily: 'BricolageGrotesque', fontSize: 32, fontWeight: FontWeight.w800, height: 1.0, color: AppColors.brand)),
                              const SizedBox(height: 8),
                              Text('${cats.length} collections to explore', style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                            ]),
                          ),
                        ),
                      for (int i = col; i < cats.length; i += 2)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: SizedBox(
                            height: const [168.0, 118.0, 118.0, 168.0, 146.0, 106.0, 106.0, 146.0, 158.0, 130.0, 130.0, 158.0][i % 12],
                            width: double.infinity,
                            child: Material(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(14),
                              clipBehavior: Clip.antiAlias,
                              child: InkWell(
                                borderRadius: BorderRadius.circular(14),
                                splashColor: AppColors.brand.withValues(alpha: .18),
                                highlightColor: AppColors.brand.withValues(alpha: .08),
                                onTap: () => context.push('/categories/${cats[i].id}?name=${Uri.encodeComponent(cats[i].name)}'),
                                child: Stack(children: [
                                  Positioned(
                                    right: -6, bottom: -18,
                                    child: Text('${i + 1}'.padLeft(2, '0'),
                                        style: TextStyle(fontFamily: 'BricolageGrotesque', 
                                            fontSize: 96, fontWeight: FontWeight.w800, height: 1,
                                            color: AppColors.textPrimary.withValues(alpha: .07))),
                                  ),
                                  Positioned(
                                    left: 16, top: 14,
                                    child: Container(width: 22, height: 3,
                                        decoration: BoxDecoration(color: AppColors.brand, borderRadius: BorderRadius.circular(2))),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.fromLTRB(16, 28, 16, 12),
                                    child: Align(
                                      alignment: Alignment.bottomLeft,
                                      child: Text(cats[i].name, maxLines: 2, overflow: TextOverflow.ellipsis,
                                          style: TextStyle(fontFamily: 'BricolageGrotesque', fontSize: 22, fontWeight: FontWeight.w700, height: 1.1)),
                                    ),
                                  ),
                                ]),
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
