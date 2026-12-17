import 'package:google_fonts/google_fonts.dart';
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
/// MediTouch iOS26-style app bar: 4-stop gradient fade, no blur.
class GlassAppBar extends StatelessWidget implements PreferredSizeWidget {
  const GlassAppBar({super.key, this.title});
  /// Null shows the logo (home). Otherwise shows the page name.
  final String? title;
  @override
  Size get preferredSize => const Size.fromHeight(78);
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter, end: Alignment.bottomCenter,
          colors: [AppColors.background, AppColors.background.withValues(alpha: .95), AppColors.background.withValues(alpha: .75), AppColors.background.withValues(alpha: 0)],
          stops: const [0.0, 0.45, 0.75, 1.0],
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: SizedBox(
            height: 46,
            child: Row(children: [
              if (title == null)
                Image.asset('assets/logo.png', height: 36, fit: BoxFit.contain)
              else
                Text(title!, style: GoogleFonts.bricolageGrotesque(
                    fontSize: 24, fontWeight: FontWeight.w700, letterSpacing: -0.4,
                    color: AppColors.textPrimary)),
            ]),
          ),
        ),
      ),
    );
  }
}
