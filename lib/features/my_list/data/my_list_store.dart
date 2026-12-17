import 'package:hive_ce_flutter/hive_ce_flutter.dart';
import '../../../core/network/circle_ftp_service.dart';
import '../../home/data/movie_post.dart';

/// Local My List + watch progress, Hive-backed.
class MyListStore {
  static const _boxName = 'my_list';
  Box get _box => Hive.box(_boxName);

  static Future<void> init() async {
    await Hive.initFlutter();
    await Hive.openBox(_boxName);
  }

  bool contains(int id) => _box.containsKey('post_$id');

  Future<void> toggle(MoviePost post) async {
    if (contains(post.idInt)) {
      await _box.delete('post_${post.idInt}');
    } else {
      await _box.put('post_${post.idInt}', {
        'id': post.idInt,
        'name': post.title,
        'image': post.backdrop,
        'imageSm': post.poster,
        'year': post.year,
        'type': post.type,
        'quality': post.quality,
        'watchTime': post.watchTime,
      });
    }
  }

  List<MoviePost> all() => [
        for (final key in _box.keys)
          if (key.toString().startsWith('post_') &&
              isValidVideoContent(_box.get(key)))
            MoviePost.fromJson(Map<String, dynamic>.from(_box.get(key) as Map)),
      ];

  Future<void> saveProgress(int id, int seconds, int totalSeconds) =>
      _box.put('progress_$id', {'seconds': seconds, 'total': totalSeconds});

  ({int seconds, int total})? progress(int id) {
    final raw = _box.get('progress_$id');
    if (raw is! Map) return null;
    return (seconds: (raw['seconds'] as num?)?.toInt() ?? 0,
        total: (raw['total'] as num?)?.toInt() ?? 0);
  }
}
