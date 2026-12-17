import '../../../core/config/app_config.dart';
class MoviePost {
  const MoviePost({required this.id, required this.title, this.poster, this.backdrop, this.year, this.rating, this.type, this.quality, this.watchTime, this.viewCount, this.fullTitle, this.categoryIds = const []});
  final Object id;
  final String title;
  final String? poster;
  final String? backdrop;
  final String? year;
  final String? rating;
  final String? type;
  final String? quality;
  final String? watchTime;
  final int? viewCount;
  final String? fullTitle;
  final List<int> categoryIds;
  int get idInt => id is int ? id as int : int.tryParse(id.toString()) ?? 0;
  factory MoviePost.fromJson(Map<String, dynamic> j) {
    String? img(Object? v) {
      if (v == null) return null;
      final s = v.toString();
      if (s.startsWith('http')) return s;
      return '${AppConfig.uploadsBase}/${s.replaceFirst(RegExp(r'^/'), '')}';
    }
    return MoviePost(
      id: j['id'] ?? j['_id'] ?? '',
      title: (j['name'] ?? j['title'] ?? 'Untitled').toString(),
      poster: img(j['image'] ?? j['imageSm'] ?? j['poster'] ?? j['thumbnail']),
      backdrop: img(j['cover'] ?? j['image'] ?? j['backdrop'] ?? j['banner']),
      year: j['year']?.toString() ?? j['releaseYear']?.toString(),
      rating: j['rating']?.toString() ?? j['imdbRating']?.toString(),
      type: j['type']?.toString() ?? j['contentType']?.toString(),
      quality: j['quality']?.toString(),
      watchTime: j['watchTime']?.toString(),
      viewCount: (j['view'] as num?)?.toInt(),
      fullTitle: j['title']?.toString(),
      categoryIds: [
        if (j['categories'] is List)
          for (final cat in j['categories'] as List)
            if (cat is Map && cat['id'] is num) (cat['id'] as num).toInt(),
      ],
    );
  }
}
