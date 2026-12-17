import 'package:flutter/foundation.dart';
import 'package:hive_ce/hive.dart';

/// App preferences, persisted in Hive and exposed as listenables so the
/// settings page and consumers stay in sync.
class SettingsStore {
  SettingsStore._();
  static final instance = SettingsStore._();

  final autoplayNextEpisode = ValueNotifier<bool>(true);

  Box? _box;
  bool _started = false;

  Future<void> init() async {
    if (_started) return;
    _started = true;
    _box = await Hive.openBox('settings');
    autoplayNextEpisode.value = _box!.get('autoplayNextEpisode') != false;
  }

  Future<void> setAutoplayNextEpisode(bool value) async {
    autoplayNextEpisode.value = value;
    await _box?.put('autoplayNextEpisode', value);
  }
}
