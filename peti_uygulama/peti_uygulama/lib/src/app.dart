import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'routing/app_router.dart';
import 'shared/theme/app_theme.dart';

class PetiApp extends ConsumerWidget {
  const PetiApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final goRouter = ref.watch(goRouterProvider);
    return MaterialApp.router(
      routerConfig: goRouter,
      title: 'Peti',
      theme: AppTheme.lightTheme,
      debugShowCheckedModeBanner: false,
    );
  }
}

