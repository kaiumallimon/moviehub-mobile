import '../../../core/config/app_config.dart';
class MoviePost {
  const MoviePost({required this.id, required this.title, this.poster, this.backdrop, this.year, this.rating, this.type, this.quality, this.watchTime});
  final Object id;
  final String title;
  final String? poster;
  final String? backdrop;
  final String? year;
  final String? rating;
  final String? type;
  final String? quality;
  final String? watchTime;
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
      poster: img(j['imageSm'] ?? j['poster'] ?? j['thumbnail'] ?? j['image']),
      backdrop: img(j['image'] ?? j['backdrop'] ?? j['banner']),
      year: j['year']?.toString() ?? j['releaseYear']?.toString(),
      rating: j['rating']?.toString() ?? j['imdbRating']?.toString(),
      type: j['type']?.toString() ?? j['contentType']?.toString(),
      quality: j['quality']?.toString(),
      watchTime: j['watchTime']?.toString(),
    );
  }
}
