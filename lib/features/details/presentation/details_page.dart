import 'package:cached_network_image/cached_network_image.dart';
import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/di/injection.dart';
import '../../../core/network/circle_ftp_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_loader.dart';
import '../../home/data/movie_post.dart';
import '../../home/presentation/widgets/movie_card.dart';
import '../../my_list/data/my_list_store.dart';
import '../data/post_details.dart';

class DetailsPage extends StatefulWidget {
  const DetailsPage({super.key, required this.id, this.initial});
  final int id;
  final MoviePost? initial;
  @override
  State<DetailsPage> createState() => _DetailsPageState();
}

class _DetailsPageState extends State<DetailsPage> {
  PostDetails? _details;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final data = await sl<CircleFtpService>().postDetails(widget.id);
    if (!mounted) return;
    setState(() {
      _loading = false;
      if (data is Map) {
        _details = PostDetails.fromJson(Map<String, dynamic>.from(data));
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final post = _details?.post ?? widget.initial;
    if (post == null) {
      return const Center(child: AppLoader());
    }
    final store = sl<MyListStore>();
    final inList = store.contains(post.idInt);
    return ListView(
      padding: const EdgeInsets.only(bottom: 120),
      children: [
        SizedBox(
          height: MediaQuery.sizeOf(context).height * .52,
          child: Stack(fit: StackFit.expand, children: [
            CachedNetworkImage(imageUrl: post.backdrop ?? post.poster ?? '', fit: BoxFit.cover),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter, end: Alignment.bottomCenter,
                  colors: [Colors.transparent, AppColors.background],
                  stops: [.45, 1.0],
                ),
              ),
            ),
            Positioned(
              left: 20, right: 20, bottom: 8,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(post.title,
                    style: GoogleFonts.bricolageGrotesque(
                        fontSize: 34, fontWeight: FontWeight.w800, height: 1.05)),
                const SizedBox(height: 8),
                Text(
                  [post.year, post.type, post.quality, post.watchTime]
                      .where((e) => e != null && e.toString().isNotEmpty)
                      .join('  •  '),
                  style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
                ),
              ]),
            ),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
          child: Row(children: [
            Expanded(
              child: FilledButton.icon(
                onPressed: () {},
                icon: const Icon(FluentIcons.play_24_filled, size: 18),
                label: const Text('Play'),
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton.icon(
                onPressed: () async {
                  await store.toggle(post);
                  if (mounted) setState(() {});
                },
                icon: Icon(inList
                    ? FluentIcons.checkmark_24_filled
                    : FluentIcons.add_24_filled, size: 18),
                label: Text(inList ? 'In My List' : 'My List'),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.surfaceElevated,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
              ),
            ),
          ]),
        ),
        if (_details?.categories.isNotEmpty ?? false)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            child: Wrap(spacing: 8, children: [
              for (final c in _details!.categories)
                Chip(label: Text(c), backgroundColor: AppColors.surfaceElevated),
            ]),
          ),
        if (_details?.description?.isNotEmpty ?? false)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            child: Text(_details!.description!,
                style: const TextStyle(color: AppColors.textSecondary, height: 1.5)),
          ),
        if (_loading)
          const Padding(padding: EdgeInsets.all(32), child: AppLoader()),
        if (_details?.episodes.isNotEmpty ?? false) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 28, 20, 12),
            child: Text('Episodes',
                style: GoogleFonts.bricolageGrotesque(
                    fontSize: 20, fontWeight: FontWeight.w700)),
          ),
          for (final ep in _details!.episodes)
            ListTile(
              leading: const Icon(FluentIcons.play_circle_24_regular,
                  color: AppColors.brand),
              title: Text(ep.title, maxLines: 1, overflow: TextOverflow.ellipsis),
              onTap: () {},
            ),
        ],
        if (_details?.similar.isNotEmpty ?? false) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 28, 20, 12),
            child: Text('More Like This',
                style: GoogleFonts.bricolageGrotesque(
                    fontSize: 20, fontWeight: FontWeight.w700)),
          ),
          SizedBox(
            height: 165,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              itemCount: _details!.similar.length,
              itemBuilder: (_, i) => Padding(
                padding: const EdgeInsets.only(right: 8),
                child: MovieCard(
                  post: _details!.similar[i],
                  onTap: () => context.push('${GoRouterState.of(context).uri.path}/../details/${_details!.similar[i].idInt}',
                      extra: _details!.similar[i]),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
