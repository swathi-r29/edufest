import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'utils/routes.dart';
import 'utils/theme.dart';
import 'providers/auth_provider.dart';
import 'providers/theme_provider.dart';

class EduFestApp extends StatefulWidget {
  const EduFestApp({super.key});
  @override State<EduFestApp> createState() => _EduFestAppState();
}

class _EduFestAppState extends State<EduFestApp> {
  late final _router;

  @override
  void initState() {
    super.initState();
    // Create router once, pass AuthProvider for refreshListenable
    _router = AppRouter.createRouter(
      context.read<AuthProvider>(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeProvider>();
    return MaterialApp.router(
      title: 'EduFest',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: theme.themeMode,
      routerConfig: _router,
    );
  }
}