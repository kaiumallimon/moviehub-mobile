import 'package:dio/dio.dart';
import '../config/app_config.dart';

/// Same content filtering as the MovieHub desktop (Electron) app:
/// strictly movies & TV series — software, games, books, tutorials,
/// apps and wrestling/documentary categories never reach the UI.
const excludedCategoryKeywords = [
  'comic & magazine',
  'comic',
  'magazine',
  'book',
  'islamic',
  'mobile apps',
  'games',
  'game',
  'pc & console',
  'software',
  'tutorial & courses',
  'tutorial',
  'course',
  'others',
  'app',
  'wwe',
  'aew',
  'wrestling',
  'documentary',
];

const excludedCategoryIds = {10, 11, 12, 13, 14, 15, 36, 85, 250};

bool isMovieOrTvCategory(dynamic category) {
  if (category is! Map) return false;
  final id = category['id'];
  final idInt = id is num ? id.toInt() : int.tryParse('$id');
  if (idInt != null && excludedCategoryIds.contains(idInt)) return false;
  final name = '${category['name'] ?? ''}'.toLowerCase().trim();
  if (name.isEmpty) return false;
  return !excludedCategoryKeywords
      .any((kw) => name == kw || name.contains(kw));
}

const _nonVideoPatterns = [
  '[dodi repack]',
  '[fitgirl]',
  'repack',
  'steamrip',
  '.iso',
  '.exe',
  '.zip',
  '.rar',
  '.apk',
  '.pdf',
  '.epub',
  '.mobi',
  'pc game',
  'pc-game',
  'trainer',
  'keygen',
  'crack',
  'setup.exe',
  'cst studio suite',
  'office.2019',
  'office 20',
  'forza horizon',
  'adobe photoshop',
  'tutorial',
  'complete course',
  'full course',
  'udemy',
  'coursera',
  'android app',
  'ios app',
  'magazine',
  'comic book',
  'wwe',
  'aew',
  'wrestling',
  'smackdown',
  'wrestlemania',
  'documentary',
];

bool isValidVideoContent(dynamic post) {
  if (post is! Map) return false;
  final type = post['type'];
  if (type == 'singleFile' || type == 'multiFile') return false;
  final cats = post['categories'];
  if (cats is List && cats.any((c) => !isMovieOrTvCategory(c))) {
    return false;
  }
  final combined =
      '${post['title'] ?? ''} ${post['name'] ?? ''} ${post['tags'] ?? ''} ${post['metaData'] ?? ''}'
          .toLowerCase();
  return !_nonVideoPatterns.any(combined.contains);
}

class CircleFtpService {
  CircleFtpService(this._dio);
  final Dio _dio;

  Future<dynamic> get(String path, {Map<String, dynamic>? query}) async {
    final res = await _dio.get('${AppConfig.circleFtpBase}$path',
        queryParameters: query);
    return res.data;
  }

  dynamic _filtered(dynamic data) {
    if (data is List) return data.where(isValidVideoContent).toList();
    if (data is Map) {
      final copy = Map<String, dynamic>.from(data);
      for (final key in ['data', 'posts']) {
        if (copy[key] is List) {
          copy[key] = (copy[key] as List).where(isValidVideoContent).toList();
        }
      }
      return copy;
    }
    return data;
  }

  Future<dynamic> categories() async {
    final data = await get('/api/categories');
    if (data is List) return data.where(isMovieOrTvCategory).toList();
    if (data is Map) {
      final copy = Map<String, dynamic>.from(data);
      for (final key in ['data', 'categories']) {
        if (copy[key] is List) {
          copy[key] =
              (copy[key] as List).where(isMovieOrTvCategory).toList();
        }
      }
      return copy;
    }
    return data;
  }

  Future<dynamic> homePosts() => get('/api/home-page/getHomePagePosts');

  Future<Map<String, dynamic>> homeSections() async {
    final data = await homePosts();
    if (data is! Map) return {};
    final copy = Map<String, dynamic>.from(data);
    for (final key in ['latestPost', 'mostVisitedPosts']) {
      if (copy[key] is List) {
        copy[key] = (copy[key] as List).where(isValidVideoContent).toList();
      }
    }
    if (copy['categoryPosts'] is List) {
      copy['categoryPosts'] = (copy['categoryPosts'] as List)
          .where(isMovieOrTvCategory)
          .map((sec) {
        final s = Map<String, dynamic>.from(sec as Map);
        for (final key in ['posts', 'data', 'items']) {
          if (s[key] is List) {
            s[key] = (s[key] as List).where(isValidVideoContent).toList();
          }
        }
        return s;
      }).toList();
    }
    return copy;
  }

  Future<dynamic> posts({int page = 1, int limit = 20}) async =>
      _filtered(await get('/api/posts', query: {'page': page, 'limit': limit}));

  Future<dynamic> search(String term) async => _filtered(
      await get('/api/posts', query: {'searchTerm': term, 'order': 'desc'}));

  Future<dynamic> postDetails(Object id) async {
    final data = await get('/api/posts/$id');
    final post = data is Map && data['data'] is Map ? data['data'] : data;
    if (!isValidVideoContent(post)) {
      throw StateError('This title is not a movie or TV series.');
    }
    return data;
  }

  Future<dynamic> categoryPosts(Object id,
          {int page = 1, int limit = 20}) async =>
      _filtered(await get('/api/posts',
          query: {'category': id, 'page': page, 'limit': limit, 'order': 'desc'}));
}
