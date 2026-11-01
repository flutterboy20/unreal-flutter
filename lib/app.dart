import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'core/design_host.dart';
import 'core/gallery/gallery_screen.dart';
import 'designs/registry.dart';

final _router = GoRouter(
  routes: [
    GoRoute(
      path: '/',
      builder: (_, _) => const GalleryScreen(),
      routes: [
        // /d/<slug>?autoplay=1&loop=1 runs the design's showcase script.
        GoRoute(
          path: 'd/:slug',
          builder: (_, state) {
            final entry = designBySlug(state.pathParameters['slug']!);
            if (entry == null) return const _NotFound();
            final query = state.uri.queryParameters;
            return DesignHost(
              entry: entry,
              autoplay: query['autoplay'] == '1',
              loop: query['loop'] == '1',
            );
          },
        ),
      ],
    ),
  ],
);

class UnrealApp extends StatelessWidget {
  const UnrealApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Unreal Flutter',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        colorSchemeSeed: const Color(0xFF7C5CFF),
        scaffoldBackgroundColor: const Color(0xFF0B0B10),
      ),
      routerConfig: _router,
    );
  }
}

class _NotFound extends StatelessWidget {
  const _NotFound();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: Text('Design not found')));
  }
}
