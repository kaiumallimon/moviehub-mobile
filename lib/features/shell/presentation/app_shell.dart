import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/glass_app_bar.dart';
import '../../../core/widgets/app_bar_title.dart';
class AppShell extends StatefulWidget {
  const AppShell({super.key, required this.navigationShell});
  final StatefulNavigationShell navigationShell;
  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int? _returnBranch;
  StatefulNavigationShell get navigationShell => widget.navigationShell;
  static const _items = [
    (FluentIcons.home_24_regular, FluentIcons.home_24_filled, 'Home'),
    (FluentIcons.grid_24_regular, FluentIcons.grid_24_filled, 'Categories'),
    (FluentIcons.search_24_regular, FluentIcons.search_24_filled, 'Search'),
    (FluentIcons.bookmark_24_regular, FluentIcons.bookmark_24_filled, 'My List'),
  ];
  @override
  Widget build(BuildContext context) {
    final location = GoRouterState.of(context).uri.path;
    final isNested = location.split('/').where((s) => s.isNotEmpty).length > 1;
    final bottomPadding = MediaQuery.paddingOf(context).bottom;
    return ValueListenableBuilder<String?>(
      valueListenable: appBarTitle,
      builder: (context, _, _) => PopScope(
        canPop: isNested,
        onPopInvokedWithResult: (didPop, _) async {
          if (didPop) return;
          final exit = await showDialog<bool>(
            context: context,
            builder: (dialogContext) => AlertDialog(
              backgroundColor: AppColors.surface,
              title: const Text('Close MovieHub?'),
              content: const Text('Do you want to exit the app?'),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext, false),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(dialogContext, true),
                  style: FilledButton.styleFrom(
                      backgroundColor: AppColors.brand),
                  child: const Text('Exit'),
                ),
              ],
            ),
          );
          if (exit == true) await SystemNavigator.pop();
        },
        child: Scaffold(
      extendBodyBehindAppBar: true,
      extendBody: true,
      appBar: GlassAppBar(
        actions: (navigationShell.currentIndex == 0 && !isNested)
            ? [
                _AppBarAction(
                  icon: FluentIcons.arrow_download_24_regular,
                  onTap: () => ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Downloads coming soon')),
                  ),
                ),
              ]
            : const [],
        onBack: (isNested || (navigationShell.currentIndex != 0 && _returnBranch != null && _returnBranch != navigationShell.currentIndex))
            ? () {
                if (isNested) {
                  context.pop();
                } else {
                  final target = _returnBranch!;
                  setState(() => _returnBranch = null);
                  navigationShell.goBranch(target);
                }
              }
            : null,
        title: (navigationShell.currentIndex == 0 && !isNested)
            ? null
            : (location.contains('/details/')
                ? (appBarTitle.value ?? '')
                : (GoRouterState.of(context).uri.queryParameters['name'] ??
                    _items[navigationShell.currentIndex].$3))),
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
        child: Row(children: [
          Expanded(child: RepaintBoundary(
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
                    // Default behavior: all pill tabs always stay,
                    // including the parent tab on nested routes.
                    const visible = [0, 1, 3];
                    final count = visible.length;
                    final itemWidth = constraints.maxWidth / count;
                    final active = visible.indexOf(navigationShell.currentIndex);
                    return Stack(children: [
                      if (active >= 0) AnimatedPositioned(
                        duration: const Duration(milliseconds: 300),
                        curve: const Cubic(0.22, 1.0, 0.36, 1.0),
                        left: active * itemWidth, top: 0, bottom: 0, width: itemWidth,
                        child: DecoratedBox(decoration: BoxDecoration(
                          color: AppColors.brand.withValues(alpha: .22),
                          borderRadius: BorderRadius.circular(999),
                        )),
                      ),
                      Row(children: [
                        for (final i in visible)
                          Expanded(child: _NavItem(icon: _items[i].$1, selectedIcon: _items[i].$2, label: _items[i].$3, selected: i == navigationShell.currentIndex,
                              onTap: () {
                                if (i == navigationShell.currentIndex) {
                                  // Default: tapping the active tab pops
                                  // back to that branch's root.
                                  setState(() => _returnBranch = null);
                                  navigationShell.goBranch(i,
                                      initialLocation: true);
                                  return;
                                }
                                if (isNested) {
                                  setState(() => _returnBranch =
                                      navigationShell.currentIndex);
                                }
                                navigationShell.goBranch(i);
                              })),
                      ]),
                    ]);
                  }),
                ),
              ),
            ),
          ),
        )),
          Padding(
            padding: const EdgeInsets.only(left: 10),
            child: ClipOval(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                child: Material(
                  color: AppColors.surface.withValues(alpha: .76),
                  shape: CircleBorder(side: BorderSide(color: Colors.white.withValues(alpha: .14))),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () {
                      if (isNested) {
                        setState(() => _returnBranch = navigationShell.currentIndex);
                      }
                      navigationShell.goBranch(2);
                    },
                    child: SizedBox(
                      width: 64, height: 64,
                      child: Icon(
                        navigationShell.currentIndex == 2
                            ? FluentIcons.search_24_filled
                            : FluentIcons.search_24_regular,
                        size: 22,
                        color: navigationShell.currentIndex == 2
                            ? AppColors.brand
                            : AppColors.textSecondary,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ]),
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

class _AppBarAction extends StatelessWidget {
  const _AppBarAction({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    return ClipOval(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Material(
          color: AppColors.surface.withValues(alpha: .76),
          shape: CircleBorder(
            side: BorderSide(color: Colors.white.withValues(alpha: .14)),
          ),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox(
              width: 38,
              height: 38,
              child: Icon(icon, size: 18, color: AppColors.textPrimary),
            ),
          ),
        ),
      ),
    );
  }
}
