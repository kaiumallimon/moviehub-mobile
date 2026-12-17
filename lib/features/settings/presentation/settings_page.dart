import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_snack_bar.dart';
import '../../downloads/data/download_service.dart';
import '../data/settings_store.dart';
import '../../../core/widgets/app_haptics.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});
  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  @override
  void initState() {
    super.initState();
    SettingsStore.instance.init();
    DownloadService.instance.init();
  }

  String _size(int bytes) {
    if (bytes <= 0) return '0 MB';
    const units = ['B', 'KB', 'MB', 'GB'];
    var value = bytes.toDouble();
    var unit = 0;
    while (value >= 1024 && unit < units.length - 1) {
      value /= 1024;
      unit++;
    }
    return '${value.toStringAsFixed(value >= 100 ? 0 : 1)} ${units[unit]}';
  }

  Future<void> _deleteCompleted() async {
    final completed = DownloadService.instance.records.value
        .where((r) => r.isComplete)
        .toList();
    if (completed.isEmpty) {
      showAppSnackBar(context, 'No completed downloads');
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Delete downloads?'),
        content: Text(
          'Delete ${completed.length} completed '
          '${completed.length == 1 ? 'download' : 'downloads'}? '
          'You can download them again anytime.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.brand),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    for (final record in completed) {
      await DownloadService.instance.delete(record);
    }
    if (mounted) showAppSnackBar(context, 'Downloads deleted');
  }

  Widget _section(String title, List<Widget> children) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 24, 4, 10),
          child: Text(
            title.toUpperCase(),
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.2,
              color: AppColors.textSecondary,
            ),
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Material(
              color: Colors.transparent,
              child: Column(children: children),
            ),
          ),
        ),
      ],
    );
  }

  Widget _toggle({
    required IconData icon,
    required String title,
    required String subtitle,
    required ValueNotifier<bool> listenable,
    required ValueChanged<bool> onChanged,
    bool divider = true,
  }) {
    return Column(
      children: [
        ValueListenableBuilder<bool>(
          valueListenable: listenable,
          builder: (_, value, _) => SwitchListTile(
            secondary: Icon(icon, color: AppColors.textPrimary),
            title: Text(title),
            subtitle: Text(
              subtitle,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
            value: value,
            activeThumbColor: AppColors.brand,
            onChanged: (v) {
              AppHaptics.selection();
              onChanged(v);
            },
          ),
        ),
        if (divider)
          const Divider(height: 1, indent: 56, color: AppColors.border),
      ],
    );
  }

  Widget _tile({
    required IconData icon,
    required String title,
    required String subtitle,
    VoidCallback? onTap,
    bool destructive = false,
    bool divider = true,
  }) {
    final color = destructive ? AppColors.brand : AppColors.textPrimary;
    return Column(
      children: [
        ListTile(
          leading: Icon(icon, color: color),
          title: Text(title, style: TextStyle(color: color)),
          subtitle: Text(
            subtitle,
            style: const TextStyle(color: AppColors.textSecondary),
          ),
          trailing: onTap == null
              ? null
              : const Icon(
                  FluentIcons.chevron_right_24_regular,
                  color: AppColors.textSecondary,
                ),
          onTap: onTap,
        ),
        if (divider)
          const Divider(height: 1, indent: 56, color: AppColors.border),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = SettingsStore.instance;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 110, 20, 120),
        children: [
          _section('Downloads', [
            ValueListenableBuilder<List<DownloadRecord>>(
              valueListenable: DownloadService.instance.records,
              builder: (_, records, _) {
                final total = records.fold<int>(
                  0,
                  (sum, r) => sum + r.downloadedBytes,
                );
                final completed = records.where((r) => r.isComplete).length;
                return _tile(
                  icon: FluentIcons.storage_24_regular,
                  title: 'Download storage',
                  subtitle:
                      '${_size(total)} used • $completed completed '
                      '${completed == 1 ? 'download' : 'downloads'}',
                  divider: false,
                );
              },
            ),
          ]),
          _section('Playback', [
            _toggle(
              icon: FluentIcons.play_circle_24_regular,
              title: 'Autoplay next episode',
              subtitle: 'Start the next episode automatically',
              listenable: settings.autoplayNextEpisode,
              onChanged: settings.setAutoplayNextEpisode,
            ),
            _toggle(
              icon: FluentIcons.phone_vibrate_24_regular,
              title: 'Haptic feedback',
              subtitle: 'Vibrate on taps and actions',
              listenable: settings.hapticFeedback,
              onChanged: settings.setHapticFeedback,
              divider: false,
            ),
          ]),
          _section('Storage', [
            _tile(
              icon: FluentIcons.delete_24_regular,
              title: 'Delete completed downloads',
              subtitle: 'Free up space used by offline videos',
              destructive: true,
              onTap: _deleteCompleted,
              divider: false,
            ),
          ]),
          _section('About', [
            _tile(
              icon: FluentIcons.info_24_regular,
              title: 'MovieHub',
              subtitle: 'Version 1.0.0',
              divider: false,
            ),
          ]),
        ],
      ),
    );
  }
}
