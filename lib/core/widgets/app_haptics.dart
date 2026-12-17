import 'package:flutter/services.dart';

import '../../features/settings/data/settings_store.dart';

/// Tasteful haptic feedback, respecting the Settings toggle.
/// light: navigation / card taps. medium: primary actions (play,
/// download). selection: switches and pickers.
abstract final class AppHaptics {
  static bool get _enabled => SettingsStore.instance.hapticFeedback.value;

  static void light() {
    if (_enabled) HapticFeedback.lightImpact();
  }

  static void medium() {
    if (_enabled) HapticFeedback.mediumImpact();
  }

  static void selection() {
    if (_enabled) HapticFeedback.selectionClick();
  }
}
