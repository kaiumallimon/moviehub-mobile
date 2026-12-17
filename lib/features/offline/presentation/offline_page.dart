import 'dart:async';

import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/server_status.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_loader.dart';
import '../../../core/widgets/app_snack_bar.dart';

/// Shown when the current network cannot reach the Circle FTP server
/// (wrong Wi-Fi, mobile data, or no connection). Downloads still work.
class OfflinePage extends StatefulWidget {
  const OfflinePage({super.key});
  @override
  State<OfflinePage> createState() => _OfflinePageState();
}

class _OfflinePageState extends State<OfflinePage> {
  Timer? _timer;
  bool _checking = false;

  @override
  void initState() {
    super.initState();
    // Auto-retry so switching to the right Wi-Fi recovers by itself.
    _timer = Timer.periodic(
      const Duration(seconds: 10),
      (_) => _retry(silent: true),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _retry({bool silent = false}) async {
    if (_checking) return;
    setState(() => _checking = true);
    final reachable = await ServerStatus.isCircleFtpReachable();
    if (!mounted) return;
    setState(() => _checking = false);
    if (reachable) {
      context.go('/');
    } else if (!silent) {
      showAppSnackBar(context, 'Still cannot reach Circle FTP');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(32, 24, 32, 48),
          child: Column(
            children: [
              const Spacer(),
              Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.border),
                ),
                child: const Icon(
                  FluentIcons.cloud_off_24_regular,
                  size: 44,
                  color: AppColors.brand,
                ),
              ),
              const SizedBox(height: 28),
              const Text(
                "Can't reach Circle FTP",
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'BricolageGrotesque',
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'MovieHub only works on a Wi-Fi network that supports '
                'Circle FTP. This connection cannot reach the server, '
                'so browsing and streaming are unavailable.\n\n'
                'Connect to your Circle FTP Wi-Fi and try again. '
                'Your downloads still work offline.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 15,
                  height: 1.5,
                  color: AppColors.textSecondary,
                ),
              ),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton.icon(
                  onPressed: _checking ? null : () => _retry(),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.brand,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: _checking
                      ? const AppLoader(radius: 9)
                      : const Icon(FluentIcons.arrow_sync_24_regular),
                  label: Text(_checking ? 'Checking…' : 'Try again'),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: OutlinedButton.icon(
                  onPressed: () => context.go('/downloads'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.textPrimary,
                    side: const BorderSide(color: AppColors.border),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(FluentIcons.arrow_download_24_regular),
                  label: const Text('Watch downloads'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
