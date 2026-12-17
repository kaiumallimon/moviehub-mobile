import 'dart:ui';

import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// MediTouch iOS26-style app bar: 4-stop gradient fade, no blur.
/// Rule: whenever a back button is present, the title is always centered.
class GlassAppBar extends StatelessWidget implements PreferredSizeWidget {
  const GlassAppBar({
    super.key,
    this.title,
    this.onBack,
    this.actions = const [],
  });

  /// Null shows the logo (home). Otherwise shows the page name.
  final String? title;
  final VoidCallback? onBack;
  final List<Widget> actions;

  @override
  Size get preferredSize => const Size.fromHeight(78);

  Widget _backButton() {
    return ClipOval(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Material(
          color: AppColors.surface.withValues(alpha: .76),
          shape: CircleBorder(
            side: BorderSide(color: Colors.white.withValues(alpha: .07)),
          ),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onBack,
            child: const SizedBox(
              width: 38,
              height: 38,
              child: Icon(
                FluentIcons.arrow_left_24_filled,
                size: 18,
                color: AppColors.brand,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _titleText(String text) {
    return Text(
      text,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(
        fontFamily: 'BricolageGrotesque',
        fontSize: 24,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.4,
        color: AppColors.textPrimary,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AppColors.background,
            AppColors.background.withValues(alpha: .95),
            AppColors.background.withValues(alpha: .75),
            AppColors.background.withValues(alpha: 0),
          ],
          stops: const [0.0, 0.45, 0.75, 1.0],
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: SizedBox(
            height: 46,
            child: onBack != null
                // Back button present: title is always truly centered,
                // regardless of actions on the right.
                ? Stack(
                    alignment: Alignment.center,
                    children: [
                      if (title != null)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 56),
                          child: _titleText(title!),
                        ),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: _backButton(),
                      ),
                      if (actions.isNotEmpty)
                        Align(
                          alignment: Alignment.centerRight,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: actions,
                          ),
                        ),
                    ],
                  )
                : Row(
                    children: [
                      if (title == null) ...[
                        Image.asset(
                          'assets/icon_lg.png',
                          height: 34,
                          width: 34,
                          fit: BoxFit.contain,
                        ),
                        const SizedBox(width: 10),
                        _titleText('Home'),
                      ] else
                        _titleText(title!),
                      if (actions.isNotEmpty) ...[const Spacer(), ...actions],
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}
