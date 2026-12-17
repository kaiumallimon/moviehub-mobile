import '../../home/data/movie_post.dart';

class EpisodeItem {
  const EpisodeItem({required this.title, required this.link});
  final String title;
  final String link;
}

class SeasonItem {
  const SeasonItem({required this.name, required this.episodes});
  final String name;
  final List<EpisodeItem> episodes;
}

class CategoryRef {
  const CategoryRef({required this.id, required this.name});
  final int id;
  final String name;
}

/// Mirrors the desktop MovieHub details payload (types/circle-ftp.ts):
/// overview is `metaData`, backdrop is `cover`, series seasons live in
/// `content` as [{seasonName, episodes:[{title, link}]}], a movie's stream
/// link is `content` as a string (or {link|streamUrl|url}).
class PostDetails {
  const PostDetails({
    required this.post,
    this.description,
    this.categories = const [],
    this.seasons = const [],
    this.episodes = const [],
    this.similar = const [],
    this.tags = const [],
    this.createdAt,
  });
  final MoviePost post;
  final String? description;
  final List<CategoryRef> categories;
  final List<SeasonItem> seasons;
  final List<EpisodeItem> episodes;
  final List<MoviePost> similar;
  final List<String> tags;
  final String? createdAt;

  bool get isSeries => seasons.isNotEmpty;

  factory PostDetails.fromJson(Map<String, dynamic> json) {
    final root = (json['data'] is Map)
        ? Map<String, dynamic>.from(json['data'] as Map)
        : json;

    EpisodeItem? episodeFrom(dynamic e) {
      if (e is! Map) return null;
      final link = (e['link'] ?? e['url'] ?? e['streamUrl'] ?? '').toString();
      // Keep episodes whose link is not uploaded yet (empty on the server)
      // so the season still shows; tapping one reports it unavailable.
      return EpisodeItem(
        title: (e['title'] ?? e['name'] ?? 'Episode').toString(),
        link: link,
      );
    }

    final seasons = <SeasonItem>[];
    final episodes = <EpisodeItem>[];
    final content = root['content'];
    if (content is List) {
      for (final s in content) {
        if (s is Map && s['episodes'] is List) {
          final eps = [
            for (final e in s['episodes'] as List)
              if (episodeFrom(e) != null) episodeFrom(e)!,
          ];
          if (eps.isNotEmpty) {
            seasons.add(SeasonItem(
              name: (s['seasonName'] ?? 'Season ${seasons.length + 1}')
                  .toString(),
              episodes: eps,
            ));
            episodes.addAll(eps);
          }
        } else if (episodeFrom(s) != null) {
          episodes.add(episodeFrom(s)!);
        }
      }
    } else if (content is String && content.trim().isNotEmpty) {
      episodes.add(EpisodeItem(title: 'Play', link: content.trim()));
    } else if (content is Map && episodeFrom(content) != null) {
      episodes.add(episodeFrom(content)!);
    }
    if (episodes.isEmpty) {
      for (final key in ['episodes', 'episodesList']) {
        if (root[key] is List) {
          for (final e in root[key] as List) {
            if (episodeFrom(e) != null) episodes.add(episodeFrom(e)!);
          }
        }
      }
    }

    final cats = <CategoryRef>[];
    if (root['categories'] is List) {
      for (final c in root['categories'] as List) {
        if (c is Map && c['name'] != null) {
          cats.add(CategoryRef(
            id: (c['id'] as num?)?.toInt() ?? 0,
            name: c['name'].toString(),
          ));
        }
      }
    }

    final similar = <MoviePost>[];
    for (final key in ['similar', 'similarPosts', 'related', 'relatedPosts']) {
      if (root[key] is List) {
        for (final item in root[key] as List) {
          if (item is Map) {
            similar.add(MoviePost.fromJson(Map<String, dynamic>.from(item)));
          }
        }
      }
    }

    final tags = (root['tags']?.toString() ?? '')
        .split(RegExp(r'[,|]'))
        .map((t) => t.trim())
        .where((t) => t.isNotEmpty)
        .toList();

    final meta = root['metaData']?.toString().trim();
    return PostDetails(
      post: MoviePost.fromJson(root),
      description: (meta != null && meta.isNotEmpty)
          ? meta
          : (root['description'] ?? root['desc'] ?? root['overview'])
              ?.toString(),
      categories: cats,
      seasons: seasons,
      episodes: episodes,
      similar: similar,
      tags: tags,
      createdAt: root['createdAt']?.toString(),
    );
  }
}
