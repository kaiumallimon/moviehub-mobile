import 'package:flutter/foundation.dart';
import 'package:hive_ce_flutter/hive_ce_flutter.dart';
import '../../../core/network/circle_ftp_service.dart';
import '../../home/data/movie_post.dart';

/// Local My List + watch progress, Hive-backed.
class MyListStore {
  static final libraryVersion = ValueNotifier<int>(0);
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

  Future<void> saveProgress(int id, int seconds, int totalSeconds,
          {String? episodeKey}) =>
      _box.put(_progressKey(id, episodeKey), {
        'seconds': seconds,
        'total': totalSeconds,
        'updatedAt': DateTime.now().millisecondsSinceEpoch,
      });

  /// In-progress titles, most recently watched first.
  List<({int id, int seconds, int total})> continueWatching() {
    final entries = <({int id, int seconds, int total, int updatedAt})>[];
    for (final key in _box.keys) {
      final k = key.toString();
      if (!k.startsWith('progress_')) continue;
      final raw = _box.get(key);
      if (raw is! Map) continue;
      final seconds = (raw['seconds'] as num?)?.toInt() ?? 0;
      final total = (raw['total'] as num?)?.toInt() ?? 0;
      if (seconds < 30 || total <= 0 || seconds >= total - 60) continue;
      entries.add((
        id: int.tryParse(k.substring(9).split('_').first) ?? 0,
        seconds: seconds,
        total: total,
        updatedAt: (raw['updatedAt'] as num?)?.toInt() ?? 0,
      ));
    }
    entries.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return [
      for (final e in entries.take(10))
        (id: e.id, seconds: e.seconds, total: e.total),
    ];
  }

  static String _progressKey(int id, String? episodeKey) {
    if (episodeKey == null || episodeKey.isEmpty) return 'progress_$id';
    // Hive keys cap at 255 chars; episode URLs are longer, so hash them.
    var hash = 5381;
    for (final unit in episodeKey.codeUnits) {
      hash = ((hash << 5) + hash + unit) & 0x7fffffffffffffff;
    }
    return 'progress_${id}_${hash.toRadixString(16)}_${episodeKey.length}';
  }

  ({int seconds, int total})? progress(int id, {String? episodeKey}) {
    final raw = _box.get(_progressKey(id, episodeKey));
    if (raw is! Map) return null;
    return (seconds: (raw['seconds'] as num?)?.toInt() ?? 0,
        total: (raw['total'] as num?)?.toInt() ?? 0);
  }

  void removeProgress(int id) {
    for (final key in _box.keys.toList()) {
      final k = key.toString();
      if (k == 'progress_$id' || k.startsWith('progress_${id}_')) {
        _box.delete(key);
      }
    }
  }

  void clearProgress() {
    libraryVersion.value++;
    for (final key in _box.keys.toList()) {
      if (key.toString().startsWith('progress_')) _box.delete(key);
    }
  }

  void clearWatchlist() {
    libraryVersion.value++;
    for (final key in _box.keys.toList()) {
      if (key.toString().startsWith('post_')) _box.delete(key);
    }
  }
}
