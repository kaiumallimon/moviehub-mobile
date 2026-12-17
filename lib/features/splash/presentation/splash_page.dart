import 'dart:async';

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
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(milliseconds: 2200), _enter);
  }

  Future<void> _enter() async {
    final reachable = await ServerStatus.isCircleFtpReachable();
    if (!mounted) return;
    context.go(reachable ? '/' : '/offline');
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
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
                    )
                    .then(delay: 700.ms)
                    .fadeOut(duration: 500.ms, curve: Curves.easeIn)
                    .scale(
                      begin: const Offset(1, 1),
                      end: const Offset(1.15, 1.15),
                      duration: 500.ms,
                      curve: Curves.easeIn,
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
