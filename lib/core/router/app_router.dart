import 'package:go_router/go_router.dart';

import '../../features/home/presentation/home_page.dart';
import '../../features/splash/presentation/splash_page.dart';
import '../../features/shell/presentation/app_shell.dart';
import '../../features/categories/presentation/categories_page.dart';
import '../../features/categories/presentation/category_page.dart';
import '../../features/search/presentation/search_page.dart';
import '../../features/details/presentation/details_page.dart';
import '../../features/my_list/presentation/my_list_page.dart';
import '../../features/home/data/movie_post.dart';
import '../../features/player/presentation/player_page.dart';
import '../../features/downloads/presentation/downloads_page.dart';
import '../../features/settings/presentation/settings_page.dart';
import '../../features/offline/presentation/offline_page.dart';

GoRoute _detailsRoute() => GoRoute(
  path: 'details/:id',
  builder: (_, state) => DetailsPage(
    id: int.parse(state.pathParameters['id']!),
    initial: state.extra is MoviePost ? state.extra as MoviePost : null,
  ),
);
final appRouter = GoRouter(
  initialLocation: '/splash',
  routes: [
    GoRoute(path: '/splash', builder: (_, _) => const SplashPage()),
    GoRoute(path: '/offline', builder: (_, _) => const OfflinePage()),
    GoRoute(
      path: '/player',
      builder: (_, state) => PlayerPage(args: state.extra as PlayerArgs),
    ),
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) =>
          AppShell(navigationShell: navigationShell),
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/',
              builder: (_, __) => const HomePage(),
              routes: [
                _detailsRoute(),
                GoRoute(
                  path: 'settings',
                  builder: (_, __) => const SettingsPage(),
                ),
                GoRoute(
                  path: 'downloads',
                  builder: (_, __) => const DownloadsPage(),
                  routes: [_detailsRoute()],
                ),
              ],
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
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
                _detailsRoute(),
              ],
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/search',
              builder: (_, __) => const SearchPage(),
              routes: [_detailsRoute()],
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/my-list',
              builder: (_, __) => const MyListPage(),
              routes: [_detailsRoute()],
            ),
          ],
        ),
      ],
    ),
  ],
);
