import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../features/home/presentation/home_page.dart';
import '../../features/splash/presentation/splash_page.dart';
import '../../features/shell/presentation/app_shell.dart';
import '../../features/categories/presentation/categories_page.dart';
import '../../features/categories/presentation/category_page.dart';
import '../../features/search/presentation/search_page.dart';
Widget _placeholder(String label) => Scaffold(body: Center(child: Text(label)));
final appRouter = GoRouter(
  initialLocation: '/splash',
  routes: [
    GoRoute(path: '/splash', builder: (_, _) => const SplashPage()),
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) => AppShell(navigationShell: navigationShell),
      branches: [
        StatefulShellBranch(routes: [GoRoute(path: '/', builder: (_, __) => const HomePage())]),
        StatefulShellBranch(routes: [
          GoRoute(
            path: '/categories',
            builder: (_, __) => const CategoriesPage(),
            routes: [
              GoRoute(
                path: ':id',
                builder: (_, state) => CategoryPage(
                  id: int.parse(state.pathParameters['id']!),
                  name: state.uri.queryParameters['name'] ?? 'Category',
                ),
              ),
            ],
          ),
        ]),
        StatefulShellBranch(routes: [GoRoute(path: '/search', builder: (_, __) => const SearchPage())]),
        StatefulShellBranch(routes: [GoRoute(path: '/my-list', builder: (_, __) => _placeholder('My List'))]),
      ],
    ),
  ],
);
