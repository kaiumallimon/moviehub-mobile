import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/glass_app_bar.dart';
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.navigationShell});
  final StatefulNavigationShell navigationShell;
  static const _items = [
    (FluentIcons.home_24_regular, FluentIcons.home_24_filled, 'Home'),
    (FluentIcons.grid_24_regular, FluentIcons.grid_24_filled, 'Categories'),
    (FluentIcons.search_24_regular, FluentIcons.search_24_filled, 'Search'),
    (FluentIcons.bookmark_24_regular, FluentIcons.bookmark_24_filled, 'My List'),
  ];
  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.paddingOf(context).bottom;
    return Scaffold(
      extendBodyBehindAppBar: true,
      extendBody: true,
      appBar: GlassAppBar(title: navigationShell.currentIndex == 0 ? null : _items[navigationShell.currentIndex].$3),
      body: navigationShell,
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.bottomCenter, end: Alignment.topCenter,
            colors: [AppColors.background, AppColors.background.withValues(alpha: .90), AppColors.background.withValues(alpha: .50), AppColors.background.withValues(alpha: 0)],
            stops: const [0.0, 0.45, 0.80, 1.0],
          ),
        ),
        padding: EdgeInsets.fromLTRB(16, 14, 16, bottomPadding > 0 ? bottomPadding + 4 : 12),
        child: RepaintBoundary(
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .34), blurRadius: 24, offset: const Offset(0, 8))],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                child: Container(
                  height: 64,
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
                  decoration: BoxDecoration(
                    color: AppColors.surface.withValues(alpha: .76),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: Colors.white.withValues(alpha: .14)),
                  ),
                  child: LayoutBuilder(builder: (context, constraints) {
                    final itemWidth = constraints.maxWidth / _items.length;
                    final active = navigationShell.currentIndex;
                    return Stack(children: [
                      AnimatedPositioned(
                        duration: const Duration(milliseconds: 300),
                        curve: const Cubic(0.22, 1.0, 0.36, 1.0),
                        left: active * itemWidth, top: 0, bottom: 0, width: itemWidth,
                        child: DecoratedBox(decoration: BoxDecoration(
                          color: AppColors.brand.withValues(alpha: .22),
                          borderRadius: BorderRadius.circular(999),
                        )),
                      ),
                      Row(children: [
                        for (var i = 0; i < _items.length; i++)
                          Expanded(child: _NavItem(icon: _items[i].$1, selectedIcon: _items[i].$2, label: _items[i].$3, selected: i == active,
                              onTap: () => navigationShell.goBranch(i))),
                      ]),
                    ]);
                  }),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
class _NavItem extends StatelessWidget {
  const _NavItem({required this.icon, required this.selectedIcon, required this.label, required this.selected, required this.onTap});
  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final fg = selected ? AppColors.brand : AppColors.textSecondary;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: SizedBox.expand(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            AnimatedScale(
              scale: selected ? 1.05 : 0.94,
              duration: const Duration(milliseconds: 240),
              curve: Curves.easeOutCubic,
              child: Icon(selected ? selectedIcon : icon, size: 21, color: fg),
            ),
            const SizedBox(height: 3),
            AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              style: TextStyle(fontSize: 10.5, height: 1.1, fontWeight: selected ? FontWeight.w600 : FontWeight.w500, color: fg),
              child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
          ]),
        ),
      ),
    );
  }
}
