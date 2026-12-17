import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:fluentui_system_icons/fluentui_system_icons.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/glass_app_bar.dart';
import '../../../core/widgets/app_bar_title.dart';
import '../../../core/di/injection.dart';
import '../../my_list/data/my_list_store.dart';
import '../../downloads/data/download_service.dart';
import '../../../core/widgets/app_haptics.dart';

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
    (
      FluentIcons.bookmark_24_regular,
      FluentIcons.bookmark_24_filled,
      'My List',
    ),
  ];
  Future<void> _showLibraryMenu(BuildContext context) async {
    final kind = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(0, 12, 0, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: .25),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 20),
                child: Text(
                  'Library Options',
                  style: TextStyle(
                    fontFamily: 'BricolageGrotesque',
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              _menuTile(
                sheetContext,
                icon: FluentIcons.history_24_regular,
                label: 'Clear Continue Watching',
                value: 'history',
              ),
              _menuTile(
                sheetContext,
                icon: FluentIcons.bookmark_24_regular,
                label: 'Clear Saved Watchlist',
                value: 'watchlist',
              ),
              _menuTile(
                sheetContext,
                icon: FluentIcons.delete_24_regular,
                label: 'Wipe All Library Data',
                value: 'all',
                destructive: true,
              ),
            ],
          ),
        ),
      ),
    );
    if (kind != null && context.mounted) {
      await _clearLibrary(context, kind);
    }
  }

  Widget _menuTile(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String value,
    bool destructive = false,
  }) {
    final color = destructive ? AppColors.brand : AppColors.textPrimary;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 20),
      leading: Icon(icon, color: color),
      title: Text(label, style: TextStyle(color: color)),
      onTap: () => Navigator.pop(context, value),
    );
  }

  Future<void> _clearLibrary(BuildContext context, String kind) async {
    final store = sl<MyListStore>();
    final title = switch (kind) {
      'history' => 'Clear Continue Watching?',
      'watchlist' => 'Clear Saved Watchlist?',
      _ => 'Wipe All Library Data?',
    };
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text(title),
        content: const Text('This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.brand),
            child: const Text('Clear'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    if (kind == 'history' || kind == 'all') store.clearProgress();
    if (kind == 'watchlist' || kind == 'all') store.clearWatchlist();
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final location = GoRouterState.of(context).uri.path;
    final isNested =
        location.split('/').where((s) => s.isNotEmpty).length > 1 ||
        location == '/downloads' ||
        location == '/settings';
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
                    backgroundColor: AppColors.brand,
                  ),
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
                    ValueListenableBuilder(
                      valueListenable: DownloadService.instance.records,
                      builder: (_, records, __) => _AppBarAction(
                        icon: FluentIcons.arrow_download_24_regular,
                        badge: records.length,
                        onTap: () => context.push('/downloads'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    _AppBarAction(
                      icon: FluentIcons.settings_24_regular,
                      onTap: () => context.push('/settings'),
                    ),
                  ]
                : (navigationShell.currentIndex == 3 && !isNested)
                ? [
                    _AppBarAction(
                      icon: FluentIcons.more_horizontal_24_regular,
                      onTap: () => _showLibraryMenu(context),
                    ),
                  ]
                : const [],
            onBack:
                (isNested ||
                    (navigationShell.currentIndex != 0 &&
                        _returnBranch != null &&
                        _returnBranch != navigationShell.currentIndex))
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
                : (location == '/downloads'
                      ? 'Downloads'
                      : location == '/settings'
                      ? 'Settings'
                      : location.contains('/details/')
                      ? (appBarTitle.value ?? '')
                      : (GoRouterState.of(context)
                                .uri
                                .queryParameters['name'] ??
                            _items[navigationShell.currentIndex].$3)),
          ),
          body: navigationShell,
          bottomNavigationBar: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
                colors: [
                  AppColors.background,
                  AppColors.background.withValues(alpha: .90),
                  AppColors.background.withValues(alpha: .50),
                  AppColors.background.withValues(alpha: 0),
                ],
                stops: const [0.0, 0.45, 0.80, 1.0],
              ),
            ),
            padding: EdgeInsets.fromLTRB(
              16,
              14,
              16,
              bottomPadding > 0 ? bottomPadding + 4 : 12,
            ),
            child: Row(
              children: [
                Expanded(
                  child: RepaintBoundary(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(999),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: .34),
                            blurRadius: 24,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                          child: Container(
                            height: 64,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 3,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.surface.withValues(alpha: .76),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: .07),
                              ),
                            ),
                            child: LayoutBuilder(
                              builder: (context, constraints) {
                                // Default behavior: all pill tabs always stay,
                                // including the parent tab on nested routes.
                                const visible = [0, 1, 3];
                                final count = visible.length;
                                final itemWidth = constraints.maxWidth / count;
                                final active = visible.indexOf(
                                  navigationShell.currentIndex,
                                );
                                return Stack(
                                  children: [
                                    if (active >= 0)
                                      AnimatedPositioned(
                                        duration: const Duration(
                                          milliseconds: 300,
                                        ),
                                        curve: const Cubic(
                                          0.22,
                                          1.0,
                                          0.36,
                                          1.0,
                                        ),
                                        left: active * itemWidth,
                                        top: 0,
                                        bottom: 0,
                                        width: itemWidth,
                                        child: DecoratedBox(
                                          decoration: BoxDecoration(
                                            color: AppColors.brand.withValues(
                                              alpha: .22,
                                            ),
                                            borderRadius: BorderRadius.circular(
                                              999,
                                            ),
                                          ),
                                        ),
                                      ),
                                    Row(
                                      children: [
                                        for (final i in visible)
                                          Expanded(
                                            child: _NavItem(
                                              icon: _items[i].$1,
                                              selectedIcon: _items[i].$2,
                                              label: _items[i].$3,
                                              selected:
                                                  i ==
                                                  navigationShell.currentIndex,
                                              onTap: () {
                                                if (i ==
                                                    navigationShell
                                                        .currentIndex) {
                                                  // Default: tapping the active tab pops
                                                  // back to that branch's root.
                                                  setState(
                                                    () => _returnBranch = null,
                                                  );
                                                  navigationShell.goBranch(
                                                    i,
                                                    initialLocation: true,
                                                  );
                                                  return;
                                                }
                                                if (isNested) {
                                                  setState(
                                                    () => _returnBranch =
                                                        navigationShell
                                                            .currentIndex,
                                                  );
                                                }
                                                navigationShell.goBranch(i);
                                              },
                                            ),
                                          ),
                                      ],
                                    ),
                                  ],
                                );
                              },
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(left: 10),
                  child: ClipOval(
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                      child: Material(
                        color: AppColors.surface.withValues(alpha: .76),
                        shape: CircleBorder(
                          side: BorderSide(
                            color: Colors.white.withValues(alpha: .07),
                          ),
                        ),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: () {
                            AppHaptics.light();
                            if (isNested) {
                              setState(
                                () => _returnBranch =
                                    navigationShell.currentIndex,
                              );
                            }
                            navigationShell.goBranch(2);
                          },
                          child: SizedBox(
                            width: 64,
                            height: 64,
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
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final fg = selected ? AppColors.brand : AppColors.textSecondary;
    return GestureDetector(
      onTap: () {
        AppHaptics.light();
        onTap();
      },
      behavior: HitTestBehavior.opaque,
      child: SizedBox.expand(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedScale(
                scale: selected ? 1.05 : 0.94,
                duration: const Duration(milliseconds: 240),
                curve: Curves.easeOutCubic,
                child: Icon(
                  selected ? selectedIcon : icon,
                  size: 21,
                  color: fg,
                ),
              ),
              const SizedBox(height: 3),
              AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                style: TextStyle(
                  fontSize: 10.5,
                  height: 1.1,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  color: fg,
                ),
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AppBarAction extends StatelessWidget {
  const _AppBarAction({
    required this.icon,
    required this.onTap,
    this.badge = 0,
  });
  final IconData icon;
  final VoidCallback onTap;
  final int badge;
  @override
  Widget build(BuildContext context) {
    final button = ClipOval(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Material(
          color: AppColors.surface.withValues(alpha: .76),
          shape: CircleBorder(
            side: BorderSide(color: Colors.white.withValues(alpha: .07)),
          ),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: () {
              AppHaptics.light();
              onTap();
            },
            child: SizedBox(
              width: 38,
              height: 38,
              child: Icon(icon, size: 18, color: AppColors.textPrimary),
            ),
          ),
        ),
      ),
    );
    if (badge == 0) return button;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        button,
        Positioned(
          top: -4,
          right: -4,
          child: Container(
            constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
            padding: const EdgeInsets.symmetric(horizontal: 5),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.brand,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: AppColors.background, width: 2),
            ),
            child: Text(
              badge > 99 ? '99+' : '$badge',
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                color: Colors.white,
                height: 1,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
