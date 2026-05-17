import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'core/theme/app_theme.dart';
import 'presentation/screens/asset_detail_screen.dart';
import 'presentation/screens/home_screen.dart';
import 'presentation/screens/project_screen.dart';
import 'presentation/screens/search_screen.dart';

class CreatorOsApp extends StatefulWidget {
  const CreatorOsApp({super.key});

  @override
  State<CreatorOsApp> createState() => _CreatorOsAppState();
}

class _CreatorOsAppState extends State<CreatorOsApp> {
  late final GoRouter _router = GoRouter(
    routes: [
      GoRoute(path: '/', builder: (context, state) => const HomeScreen()),
      GoRoute(
          path: '/project/:id',
          builder: (context, state) =>
              ProjectScreen(projectId: state.pathParameters['id']!)),
      GoRoute(
        path: '/project/:id/asset/:assetId',
        builder: (context, state) => AssetDetailScreen(
          projectId: state.pathParameters['id']!,
          assetId: state.pathParameters['assetId']!,
        ),
      ),
      GoRoute(
          path: '/search', builder: (context, state) => const SearchScreen()),
    ],
  );

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'CreatorOS',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      routerConfig: _router,
    );
  }

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }
}
