import '../../home/data/movie_post.dart';

class EpisodeItem {
  const EpisodeItem({required this.title, required this.link});
  final String title;
  final String link;
}

class PostDetails {
  const PostDetails({
    required this.post,
    this.description,
    this.categories = const [],
    this.episodes = const [],
    this.similar = const [],
  });
  final MoviePost post;
  final String? description;
  final List<String> categories;
  final List<EpisodeItem> episodes;
  final List<MoviePost> similar;

  factory PostDetails.fromJson(Map<String, dynamic> json) {
    final root = (json['data'] is Map)
        ? Map<String, dynamic>.from(json['data'] as Map)
        : json;
    final episodes = <EpisodeItem>[];
    void collect(dynamic raw) {
      if (raw is List) {
        for (final e in raw) {
          if (e is Map) {
            final link = (e['link'] ?? e['url'] ?? e['file'] ?? '').toString();
            if (link.isNotEmpty) {
              episodes.add(EpisodeItem(
                title: (e['title'] ?? e['name'] ?? 'Episode').toString(),
                link: link,
              ));
            }
            collect(e['episodes']);
          }
        }
      }
    }
    collect(root['episodes']);
    collect(root['episodesList']);
    collect(root['seasons']);
    final single = (root['link'] ?? root['videoLink'] ?? root['file'] ?? '').toString();
    if (episodes.isEmpty && single.isNotEmpty) {
      episodes.add(EpisodeItem(title: 'Play', link: single));
    }
    final cats = <String>[];
    if (root['categories'] is List) {
      for (final c in root['categories'] as List) {
        if (c is Map && c['name'] != null) cats.add(c['name'].toString());
        if (c is String) cats.add(c);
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
    return PostDetails(
      post: MoviePost.fromJson(root),
      description: (root['description'] ?? root['desc'] ?? root['overview'])?.toString(),
      categories: cats,
      episodes: episodes,
      similar: similar,
    );
  }
}
