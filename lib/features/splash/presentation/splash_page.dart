import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/server_status.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_loader.dart';

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> {
  @override
  void initState() {
    super.initState();
    _enter();
  }

  Future<void> _enter() async {
    // Probe runs alongside the splash animation; the logo stays on
    // screen until we navigate, however long the check takes.
    final results = await Future.wait([
      ServerStatus.isCircleFtpReachable(),
      Future<void>.delayed(const Duration(milliseconds: 2200)),
    ]);
    if (!mounted) return;
    context.go(results.first == true ? '/' : '/offline');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          Center(
            child:
                Image.asset(
                      'assets/icon_lg.png',
                      width: 120,
                      height: 120,
                      fit: BoxFit.contain,
                    )
                    .animate()
                    .fadeIn(duration: 600.ms, curve: Curves.easeOut)
                    .scale(
                      begin: const Offset(.85, .85),
                      end: const Offset(1, 1),
                      duration: 900.ms,
                      curve: Curves.easeOutCubic,
                    ),
          ),
          const Positioned(
            left: 0,
            right: 0,
            bottom: 56,
            child: Center(child: AppLoader(radius: 12)),
          ),
        ],
      ),
    );
  }
}
