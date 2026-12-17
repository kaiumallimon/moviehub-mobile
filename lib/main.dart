import 'package:flutter/material.dart';
import 'package:media_kit/media_kit.dart';
import 'core/di/injection.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  MediaKit.ensureInitialized();
  await configureDependencies();
  runApp(const MovieHubApp());
}
class MovieHubApp extends StatelessWidget {
  const MovieHubApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp.router(
    debugShowCheckedModeBanner: false,
    title: 'MovieHub',
    theme: AppTheme.dark,
    routerConfig: appRouter,
    scrollBehavior: const BouncingScrollBehavior(),
  );
}

class BouncingScrollBehavior extends MaterialScrollBehavior {
  const BouncingScrollBehavior();
  @override
  ScrollPhysics getScrollPhysics(BuildContext context) =>
      const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics());
}
