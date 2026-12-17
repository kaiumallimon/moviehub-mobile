import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:media_kit/media_kit.dart';

import 'core/di/injection.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'features/downloads/data/download_service.dart';
import 'features/settings/data/settings_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // App interface is always portrait; only the player goes landscape.
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  MediaKit.ensureInitialized();
  await configureDependencies();
  runApp(const MovieHubApp());
  // Downloads initialize after first frame so they can never block splash.
  unawaited(DownloadService.instance.init());
  unawaited(SettingsStore.instance.init());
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
