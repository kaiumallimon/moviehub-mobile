import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:io';

import 'package:background_downloader/background_downloader.dart';
import 'package:flutter/foundation.dart';
import 'package:hive_ce/hive.dart';
import 'package:path_provider/path_provider.dart';

class DownloadRecord {
  const DownloadRecord({
    required this.taskId,
    required this.postId,
    required this.title,
    required this.url,
    required this.filename,
    this.poster,
    this.episodeTitle,
    this.status = 'queued',
    this.progress = 0,
    this.fileSize = 0,
    this.createdAt = 0,
    this.speedMBps = 0,
    this.etaSeconds = 0,
    this.detailsJson,
  });
  final String taskId;
  final int postId;
  final String title;
  final String url;
  final String filename;
  final String? poster;
  final String? episodeTitle;
  final String status;
  final double progress;
  final int fileSize;
  final int createdAt;
  final double speedMBps;
  final int etaSeconds;

  /// Full post-details JSON snapshot, so the details page works offline.
  final String? detailsJson;

  bool get isComplete => status == 'complete';
  bool get isActive =>
      status == 'running' || status == 'enqueued' || status == 'waitingToRetry';
  bool get isPaused => status == 'paused';

  /// Bytes actually on disk: full size when complete, the downloaded
  /// fraction while running or paused.
  int get downloadedBytes =>
      isComplete ? fileSize : (fileSize * progress).round();

  DownloadRecord copyWith({
    String? status,
    double? progress,
    int? fileSize,
    double? speedMBps,
    int? etaSeconds,
    String? detailsJson,
  }) => DownloadRecord(
    taskId: taskId,
    postId: postId,
    title: title,
    url: url,
    filename: filename,
    poster: poster,
    episodeTitle: episodeTitle,
    status: status ?? this.status,
    progress: progress ?? this.progress,
    fileSize: fileSize ?? this.fileSize,
    createdAt: createdAt,
    speedMBps: speedMBps ?? this.speedMBps,
    etaSeconds: etaSeconds ?? this.etaSeconds,
    detailsJson: detailsJson ?? this.detailsJson,
  );

  Map<String, dynamic> toJson() => {
    'taskId': taskId,
    'postId': postId,
    'title': title,
    'url': url,
    'filename': filename,
    'poster': poster,
    'episodeTitle': episodeTitle,
    'status': status,
    'progress': progress,
    'fileSize': fileSize,
    'createdAt': createdAt,
    'detailsJson': detailsJson,
  };

  factory DownloadRecord.fromJson(Map<dynamic, dynamic> j) => DownloadRecord(
    taskId: j['taskId'] as String,
    postId: (j['postId'] as num).toInt(),
    title: j['title'] as String? ?? 'Download',
    url: j['url'] as String? ?? '',
    filename: j['filename'] as String? ?? '',
    poster: j['poster'] as String?,
    episodeTitle: j['episodeTitle'] as String?,
    status: j['status'] as String? ?? 'queued',
    progress: (j['progress'] as num?)?.toDouble() ?? 0,
    fileSize: (j['fileSize'] as num?)?.toInt() ?? 0,
    createdAt: (j['createdAt'] as num?)?.toInt() ?? 0,
    detailsJson: j['detailsJson'] as String?,
  );
}

/// Background downloads with local notifications. Every task belongs to the
/// 'moviehub' group, so the notification panel shows one grouped progress
/// notification per download plus a group summary when several run at once.
class DownloadService {
  DownloadService._();
  static final DownloadService instance = DownloadService._();

  static const _group = 'moviehub';
  final ValueNotifier<List<DownloadRecord>> records =
      ValueNotifier<List<DownloadRecord>>([]);
  Box? _box;
  bool _started = false;
  final Set<String> _fallbackDone = {};
  Future<void> _startLock = Future.value();
  int _counter = 0;

  Future<void> init() async {
    if (_started) return;
    _started = true;
    _box = await Hive.openBox('downloads');
    _reload();
    final downloader = FileDownloader();
    downloader.configureNotificationForGroup(
      _group,
      running: const TaskNotification(
        'Downloading {displayName}',
        '{progress}',
      ),
      complete: const TaskNotification(
        'Download complete',
        '{displayName} is ready to watch offline',
      ),
      error: const TaskNotification(
        'Download failed',
        '{displayName} could not be downloaded',
      ),
      paused: const TaskNotification('Download paused', '{displayName}'),
      progressBar: true,
      groupNotificationId: 'moviehub-downloads',
    );
    // Allow several downloads at once instead of one-by-one queueing.
    await downloader.configure(globalConfig: (Config.holdingQueue, (3, 3, 3)));
    downloader.updates.listen(_onUpdate);
    try {
      await downloader.start();
    } catch (_) {
      // Native plugin not registered yet (hot restart after adding it).
      // A full rebuild registers it; downloads retry on next start().
      _started = false;
      return;
    }
    // Cancel orphan native tasks (no matching record) so they cannot
    // occupy concurrency slots and block the queue forever.
    try {
      final known = records.value.map((r) => r.taskId).toSet();
      final orphans = (await downloader.allTasks(allGroups: true))
          .where((task) => !known.contains(task.taskId))
          .map((task) => task.taskId)
          .toList();
      if (orphans.isNotEmpty) {
        await downloader.cancelTasksWithIds(orphans);
      }
    } catch (_) {}
    // Reconcile records with tasks that finished while the app was closed.
    for (final record in List.of(records.value)) {
      if (record.isComplete) continue;
      final task = await downloader.taskForId(record.taskId);
      if (task == null) {
        final file = await fileFor(record);
        if (await file.exists() && await file.length() > 0) {
          await _save(
            record.copyWith(
              status: 'complete',
              progress: 1,
              fileSize: await file.length(),
            ),
          );
        }
      }
    }
  }

  void _reload() {
    final box = _box;
    if (box == null) return;
    final list = <DownloadRecord>[];
    for (final key in box.keys) {
      final value = box.get(key);
      if (value is Map) list.add(DownloadRecord.fromJson(value));
    }
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    records.value = list;
  }

  Future<void> _save(DownloadRecord record) async {
    await _box?.put(record.taskId, record.toJson());
    _reload();
  }

  void _onUpdate(TaskUpdate update) {
    final index = records.value.indexWhere(
      (r) => r.taskId == update.task.taskId,
    );
    if (index < 0) return;
    var record = records.value[index];
    if (update is TaskStatusUpdate) {
      record = record.copyWith(
        status: update.status.name,
        progress: update.status == TaskStatus.complete ? 1 : record.progress,
        speedMBps: 0,
        etaSeconds: 0,
      );
      _save(record);
      if (update.status == TaskStatus.failed &&
          record.fileSize >= 16 * 1024 * 1024 &&
          !_fallbackDone.contains(record.url)) {
        // Parallel download failed despite range support: retry once
        // over a single connection.
        _fallbackDone.add(record.url);
        _box?.delete(record.taskId).then((_) {
          _reload();
          start(
            postId: record.postId,
            title: record.title,
            url: record.url,
            poster: record.poster,
            episodeTitle: record.episodeTitle,
            forceSingle: true,
          );
        });
      }
      if (update.status == TaskStatus.complete) {
        fileFor(record).then((f) async {
          if (await f.exists()) {
            _save(record.copyWith(fileSize: await f.length()));
          }
        });
      }
    } else if (update is TaskProgressUpdate) {
      // Pausing emits a 0-progress update; never let progress go backwards.
      if (record.isPaused) return;
      final incoming = update.progress.clamp(0.0, 1.0);
      if (incoming < record.progress) return;
      final next = record.copyWith(
        status: 'running',
        progress: incoming,
        fileSize: update.expectedFileSize > 0
            ? update.expectedFileSize
            : record.fileSize,
        speedMBps: update.hasNetworkSpeed ? update.networkSpeed : 0,
        etaSeconds: update.hasTimeRemaining
            ? update.timeRemaining.inSeconds
            : 0,
      );
      // Update UI in memory; persist less often to avoid Hive churn.
      final list = List.of(records.value)..[index] = next;
      records.value = list;
      if ((update.progress * 20).round() != (record.progress * 20).round()) {
        _box?.put(next.taskId, next.toJson());
      }
    }
  }

  Future<Directory> _dir() async {
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory('${docs.path}/downloads');
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  /// Stored details snapshot for a post, if any download carries one.
  String? detailsSnapshotFor(int postId) {
    for (final r in records.value) {
      if (r.postId == postId && (r.detailsJson?.isNotEmpty ?? false)) {
        return r.detailsJson;
      }
    }
    return null;
  }

  /// Backfill the details snapshot onto older downloads of this post.
  Future<void> attachDetails(int postId, String detailsJson) async {
    for (final r in List.of(records.value)) {
      if (r.postId == postId && r.detailsJson != detailsJson) {
        await _save(r.copyWith(detailsJson: detailsJson));
      }
    }
  }

  Future<File> fileFor(DownloadRecord record) async {
    final dir = await _dir();
    return File('${dir.path}/${record.filename}');
  }

  String _filenameFor(String title, String url, String taskId) {
    final ext = Uri.tryParse(url)?.path.split('.').last.toLowerCase();
    final safeExt = (ext != null && ext.length <= 5 && !ext.contains('/'))
        ? ext
        : 'mp4';
    final safeTitle = title
        .replaceAll(RegExp(r'[^A-Za-z0-9 _-]'), '')
        .trim()
        .replaceAll(RegExp(r'\s+'), '_');
    return '${safeTitle.isEmpty ? 'moviehub' : safeTitle}_$taskId.$safeExt';
  }

  /// Probes whether the server supports Range requests, returning the
  /// total file size when it does. Null means: use a single connection.
  Future<int?> _probeRangeSupport(String url) async {
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 10);
    try {
      final request = await client.getUrl(Uri.parse(url));
      request.headers.set(HttpHeaders.rangeHeader, 'bytes=0-0');
      final response = await request.close().timeout(
        const Duration(seconds: 15),
      );
      final contentRange = response.headers.value(
        HttpHeaders.contentRangeHeader,
      );
      await response.drain<void>();
      if (response.statusCode != 206 || contentRange == null) return null;
      final total = int.tryParse(contentRange.split('/').last.trim());
      return (total != null && total > 0) ? total : null;
    } catch (_) {
      return null;
    } finally {
      client.close(force: true);
    }
  }

  /// Starts (or returns the existing) download for [url].
  Future<DownloadRecord> start({
    required int postId,
    required String title,
    required String url,
    String? poster,
    String? episodeTitle,
    String? detailsJson,
    bool forceSingle = false,
  }) {
    // Serialize starts: rapid episode taps must not race on Hive,
    // task ids, or filenames.
    final completer = Completer<DownloadRecord>();
    _startLock = _startLock.then((_) async {
      try {
        completer.complete(
          await _start(
            postId: postId,
            title: title,
            url: url,
            poster: poster,
            episodeTitle: episodeTitle,
            detailsJson: detailsJson,
            forceSingle: forceSingle,
          ),
        );
      } catch (e, s) {
        completer.completeError(e, s);
      }
    });
    return completer.future;
  }

  Future<DownloadRecord> _start({
    required int postId,
    required String title,
    required String url,
    String? poster,
    String? episodeTitle,
    String? detailsJson,
    bool forceSingle = false,
  }) async {
    await init();
    for (final r in records.value) {
      if (r.url == url && r.status != 'failed' && r.status != 'canceled') {
        return r;
      }
    }
    // Notification permission (Android 13+); harmless if already granted.
    await FileDownloader().permissions.request(PermissionType.notifications);
    final taskId =
        '${DateTime.now().millisecondsSinceEpoch}-${_counter++}-'
        '${Random().nextInt(1 << 30)}';
    final displayName = episodeTitle == null ? title : '$title — $episodeTitle';
    final filename = _filenameFor(displayName, url, taskId);
    final record = DownloadRecord(
      taskId: taskId,
      postId: postId,
      title: title,
      url: url,
      filename: filename,
      poster: poster,
      episodeTitle: episodeTitle,
      detailsJson: detailsJson,
      status: 'enqueued',
      createdAt: DateTime.now().millisecondsSinceEpoch,
    );
    final totalSize = forceSingle ? null : await _probeRangeSupport(url);
    final sized = totalSize == null
        ? record
        : record.copyWith(fileSize: totalSize);
    await _save(sized);
    final dir = await _dir();
    // Multi-connection: 4 parallel chunks for large files when the
    // server supports ranges; single connection otherwise.
    final chunks = (totalSize != null && totalSize >= 64 * 1024 * 1024)
        ? 4
        : (totalSize != null && totalSize >= 16 * 1024 * 1024)
        ? 2
        : 1;
    final task = chunks > 1
        ? ParallelDownloadTask(
            taskId: taskId,
            url: url,
            filename: filename,
            directory: 'downloads',
            baseDirectory: BaseDirectory.applicationDocuments,
            group: _group,
            displayName: displayName,
            updates: Updates.statusAndProgress,
            allowPause: true,
            retries: 3,
            chunks: chunks,
            metaData: jsonEncode({'postId': postId, 'title': title}),
          )
        : DownloadTask(
            taskId: taskId,
            url: url,
            filename: filename,
            directory: 'downloads',
            baseDirectory: BaseDirectory.applicationDocuments,
            group: _group,
            displayName: displayName,
            updates: Updates.statusAndProgress,
            allowPause: true,
            retries: 3,
            metaData: jsonEncode({'postId': postId, 'title': title}),
          );
    assert(dir.path.endsWith('downloads'));
    await FileDownloader().enqueue(task);
    return sized;
  }

  Future<void> pause(DownloadRecord record) async {
    final current = records.value.firstWhere(
      (r) => r.taskId == record.taskId,
      orElse: () => record,
    );
    if (!current.isActive) return;
    await _save(current.copyWith(status: 'paused'));
    try {
      final task = await FileDownloader().taskForId(record.taskId);
      if (task is DownloadTask) await FileDownloader().pause(task);
    } catch (_) {}
  }

  Future<void> resume(DownloadRecord record) async {
    final current = records.value.firstWhere(
      (r) => r.taskId == record.taskId,
      orElse: () => record,
    );
    // Only a paused task can resume; queued/running ones are already going.
    if (current.isActive) return;
    try {
      final task = await FileDownloader().taskForId(record.taskId);
      if (task is DownloadTask) {
        await _save(current.copyWith(status: 'enqueued'));
        await FileDownloader().resume(task);
        return;
      }
    } catch (_) {
      // Fall through to a fresh start below.
    }
    // Task gone (e.g. after failure): start again from scratch.
    await _box?.delete(record.taskId);
    _reload();
    await start(
      postId: record.postId,
      title: record.title,
      url: record.url,
      poster: record.poster,
      episodeTitle: record.episodeTitle,
    );
  }

  Future<void> cancel(DownloadRecord record) async {
    await FileDownloader().cancelTaskWithId(record.taskId);
    await _save(record.copyWith(status: 'canceled', progress: 0));
  }

  Future<void> delete(DownloadRecord record) async {
    await FileDownloader().cancelTaskWithId(record.taskId);
    final file = await fileFor(record);
    if (await file.exists()) await file.delete();
    await _box?.delete(record.taskId);
    _reload();
  }
}
