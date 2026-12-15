import 'package:flutter/material.dart';

import '../core/constants/app_constants.dart';
import '../features/home/presentation/home_screen.dart';
import '../features/splash/splash_screen.dart';
import 'routes.dart';
import 'theme.dart';

/// Root Material application configured with dark wooden theme and routes.
class ChessApp extends StatelessWidget {
  const ChessApp({super.key, this.showSplash = true});

  /// Show the animated splash before Home (disabled in widget tests).
  final bool showSplash;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      // `home` (not initialRoute '/splash') so Home is not also stacked
      // beneath the splash; the splash replaces itself with Home.
      home: showSplash ? const SplashScreen() : const HomeScreen(),
      onGenerateRoute: AppRoutes.onGenerateRoute,
    );
  }
}
