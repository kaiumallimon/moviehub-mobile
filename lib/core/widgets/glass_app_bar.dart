import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_colors.dart';
/// MediTouch iOS26-style app bar: 4-stop gradient fade, no blur.
class GlassAppBar extends StatelessWidget implements PreferredSizeWidget {
  const GlassAppBar({super.key, this.title = 'MovieHub'});
  final String title;
  @override
  Size get preferredSize => const Size.fromHeight(54);
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter, end: Alignment.bottomCenter,
          colors: [AppColors.background, AppColors.background.withValues(alpha: .90), AppColors.background.withValues(alpha: .50), AppColors.background.withValues(alpha: 0)],
          stops: const [0.0, 0.45, 0.80, 1.0],
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: SizedBox(
            height: 46,
            child: Row(children: [
              const Icon(Icons.play_circle_fill, color: AppColors.brand, size: 28),
              const SizedBox(width: 10),
              Text(title, style: GoogleFonts.bricolageGrotesque(fontSize: 22, fontWeight: FontWeight.w700, letterSpacing: -0.4, color: AppColors.textPrimary)),
            ]),
          ),
        ),
      ),
    );
  }
}
