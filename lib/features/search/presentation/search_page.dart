import 'dart:async';

import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/injection.dart';
import '../../../core/network/circle_ftp_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_loader.dart';
import '../../../core/widgets/poster_shimmer.dart';
import '../../categories/data/movie_category.dart';
import '../../home/data/movie_post.dart';
import '../../home/presentation/widgets/movie_card.dart';

/// Search & discovery, mirroring the desktop Electron app: popular tags,
/// category pills, format filter, sorting, and instant debounced search.
class SearchPage extends StatefulWidget {
  const SearchPage({super.key});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  static const _popularTags = [
    'Avatar',
    'Marvel',
    'Anime',
    'Hindi Movies',
    'English Movies',
    'Mirzapur',
    'Dubbed Series',
    'Action',
    'Thriller',
    'Animation',
    'South Indian',
  ];

  final _controller = TextEditingController();
  Timer? _debounce;
  int _requestId = 0;

  String _query = '';
  int? _categoryId;
  String _type = 'all'; // all | singleVideo | series
  String _sort = 'view.desc'; // view.desc | year.desc | name.asc

  List<MovieCategory> _categories = const [];
  List<MoviePost> _initial = const [];
  List<MoviePost> _results = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadInitial();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _loadInitial() async {
    final service = sl<CircleFtpService>();
    try {
      final results = await Future.wait([
        service.categories(),
        service.homeSections(),
      ]);
      if (!mounted) return;
      final catsRaw = results[0];
      final catList = catsRaw is List
          ? catsRaw
          : (catsRaw is Map
              ? (catsRaw['data'] ?? catsRaw['categories'] ?? const [])
              : const []);
      final home = results[1];
      final most = home is Map ? (home['mostVisitedPosts'] ?? const []) : const [];
      setState(() {
        _categories = [
          for (final item in catList as List)
            if (item is Map)
              MovieCategory.fromJson(Map<String, dynamic>.from(item)),
        ];
        _initial = _parse(most);
        _results = _applyFilters(_initial);
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<MoviePost> _parse(Object? raw) => [
        if (raw is List)
          for (final item in raw)
            if (item is Map)
              MoviePost.fromJson(Map<String, dynamic>.from(item)),
      ];

  List<MoviePost> _applyFilters(List<MoviePost> list) {
    var out = [...list];
    if (_categoryId != null && _query.trim().isNotEmpty) {
      out = out.where((m) => m.categoryIds.contains(_categoryId)).toList();
    }
    if (_type != 'all') {
      out = out.where((m) => m.type == _type).toList();
    }
    switch (_sort) {
      case 'year.desc':
        out.sort((a, b) => (b.year ?? '').compareTo(a.year ?? ''));
      case 'name.asc':
        out.sort((a, b) => a.title.compareTo(b.title));
      default:
        out.sort((a, b) => (b.viewCount ?? 0).compareTo(a.viewCount ?? 0));
    }
    return out;
  }

  void _schedule() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 250), _execute);
  }

  Future<void> _execute() async {
    final requestId = ++_requestId;
    final service = sl<CircleFtpService>();
    setState(() => _loading = true);
    try {
      List<MoviePost> fetched;
      if (_query.trim().isNotEmpty) {
        final data = await service.search(_query.trim());
        final list =
            data is List ? data : (data is Map ? (data['posts'] ?? data['data']) : null);
        fetched = _parse(list);
      } else if (_categoryId != null) {
        final data = await service.categoryPosts(_categoryId!, page: 1, limit: 60);
        final list =
            data is List ? data : (data is Map ? (data['posts'] ?? data['data']) : null);
        fetched = _parse(list);
      } else {
        fetched = _initial;
      }
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _results = _applyFilters(fetched);
        _loading = false;
      });
    } catch (_) {
      if (!mounted || requestId != _requestId) return;
      setState(() => _loading = false);
    }
  }

  void _setQuery(String q) {
    setState(() => _query = q);
    _schedule();
  }

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 120, 20, 0),
          sliver: SliverList.list(children: [
            Row(children: [
              Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: AppColors.brand,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              const Text(
                'EXPLORE & DISCOVER',
                style: TextStyle(
                  color: AppColors.brand,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 2,
                ),
              ),
              const Spacer(),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .06),
                  borderRadius: BorderRadius.circular(999),
                  border:
                      Border.all(color: Colors.white.withValues(alpha: .10)),
                ),
                child: Text(
                  _loading ? 'Searching...' : '${_results.length} Results',
                  style: const TextStyle(
                      color: AppColors.textSecondary, fontSize: 11),
                ),
              ),
            ]),
            const SizedBox(height: 6),
            const Text(
              'Search Catalog',
              style: TextStyle(
                fontFamily: 'BricolageGrotesque',
                fontSize: 34,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Instant search across the full Circle FTP library.',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
            ),
            const SizedBox(height: 18),
            TextField(
              controller: _controller,
              onChanged: _setQuery,
              textInputAction: TextInputAction.search,
              style: const TextStyle(color: AppColors.textPrimary),
              decoration: InputDecoration(
                hintText: 'Search movies, anime, TV series, year...',
                hintStyle: const TextStyle(color: AppColors.textSecondary),
                prefixIcon: const Icon(FluentIcons.search_24_regular,
                    color: AppColors.textSecondary),
                suffixIcon: _loading
                    ? const Padding(
                        padding: EdgeInsets.all(14),
                        child: AppLoader(radius: 9),
                      )
                    : _query.isEmpty
                        ? null
                        : IconButton(
                            icon: const Icon(Icons.close,
                                color: AppColors.textSecondary, size: 18),
                            onPressed: () {
                              _controller.clear();
                              _setQuery('');
                            },
                          ),
                filled: true,
                fillColor: AppColors.surface,
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide:
                      BorderSide(color: Colors.white.withValues(alpha: .15)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(color: AppColors.brand),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const Text(
                  'POPULAR:',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 11,
                    letterSpacing: 1.2,
                  ),
                ),
                for (final tag in _popularTags)
                  _chip(
                    tag,
                    selected: _query.toLowerCase() == tag.toLowerCase(),
                    onTap: () {
                      _controller.text = tag;
                      _setQuery(tag);
                    },
                  ),
              ],
            ),
            const SizedBox(height: 16),
            const Divider(color: AppColors.border, height: 1),
            SizedBox(
              height: 52,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(vertical: 10),
                children: [
                  _chip(
                    'All Categories',
                    selected: _categoryId == null,
                    onTap: () {
                      setState(() => _categoryId = null);
                      _schedule();
                    },
                  ),
                  for (final cat in _categories) ...[
                    const SizedBox(width: 8),
                    _chip(
                      cat.name,
                      selected: _categoryId == cat.id,
                      onTap: () {
                        setState(() =>
                            _categoryId = _categoryId == cat.id ? null : cat.id);
                        _schedule();
                      },
                    ),
                  ],
                ],
              ),
            ),
            const Divider(color: AppColors.border, height: 1),
            const SizedBox(height: 12),
            Row(children: [
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .04),
                  borderRadius: BorderRadius.circular(999),
                  border:
                      Border.all(color: Colors.white.withValues(alpha: .10)),
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  _segment('All', 'all'),
                  _segment('Movies', 'singleVideo'),
                  _segment('Series', 'series'),
                ]),
              ),
              const Spacer(),
              PopupMenuButton<String>(
                initialValue: _sort,
                color: AppColors.surfaceElevated,
                onSelected: (v) {
                  setState(() => _sort = v);
                  _schedule();
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'view.desc', child: Text('Most viewed')),
                  PopupMenuItem(value: 'year.desc', child: Text('Newest year')),
                  PopupMenuItem(value: 'name.asc', child: Text('Name A-Z')),
                ],
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: .04),
                    borderRadius: BorderRadius.circular(999),
                    border:
                        Border.all(color: Colors.white.withValues(alpha: .10)),
                  ),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Text(
                      switch (_sort) {
                        'year.desc' => 'Newest',
                        'name.asc' => 'A-Z',
                        _ => 'Most viewed',
                      },
                      style: const TextStyle(
                          color: AppColors.textPrimary, fontSize: 12),
                    ),
                    const SizedBox(width: 4),
                    const Icon(Icons.keyboard_arrow_down,
                        color: AppColors.textSecondary, size: 16),
                  ]),
                ),
              ),
            ]),
            const SizedBox(height: 16),
          ]),
        ),
        if (_loading && _results.isEmpty)
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 120),
            sliver: SliverGrid.builder(
              gridDelegate:
                  const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
                childAspectRatio: 2 / 3,
              ),
              itemCount: 9,
              itemBuilder: (_, _) => const PosterShimmer(),
            ),
          )
        else if (_results.isEmpty)
          const SliverFillRemaining(
            hasScrollBody: false,
            child: Center(
              child: Text('No results',
                  style: TextStyle(color: AppColors.textSecondary)),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 120),
            sliver: SliverGrid.builder(
              gridDelegate:
                  const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
                childAspectRatio: 2 / 3,
              ),
              itemCount: _results.length,
              itemBuilder: (_, i) => MovieCard(
                post: _results[i],
                width: double.infinity,
                onTap: () => context.push(
                  '/search/details/${_results[i].idInt}',
                  extra: _results[i],
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _chip(String label,
      {required bool selected, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.brand
              : Colors.white.withValues(alpha: .04),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected
                ? AppColors.brand
                : Colors.white.withValues(alpha: .06),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : AppColors.textSecondary,
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
    );
  }

  Widget _segment(String label, String value) {
    final selected = _type == value;
    return GestureDetector(
      onTap: () {
        setState(() => _type = value);
        _schedule();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: selected
              ? Colors.white.withValues(alpha: .20)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : AppColors.textSecondary,
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}
