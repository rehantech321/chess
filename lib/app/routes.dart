import 'package:flutter/material.dart';

import '../features/game_history/presentation/game_history_screen.dart';
import '../features/gameplay/presentation/game_screen.dart';
import '../features/home/presentation/home_screen.dart';
import '../features/learn/presentation/how_to_play_screen.dart';
import '../features/quiz/presentation/quiz_screen.dart';
import '../features/settings/presentation/settings_screen.dart';
import '../shared/models/game_config.dart';

/// Named routes for top-level navigation.
abstract final class AppRoutes {
  static const String home = '/';
  static const String game = '/game';
  static const String history = '/history';
  static const String settings = '/settings';
  static const String howToPlay = '/how-to-play';
  static const String quiz = '/quiz';

  static Route<dynamic> onGenerateRoute(RouteSettings routeSettings) {
    switch (routeSettings.name) {
      case game:
        final config = routeSettings.arguments is GameConfig
            ? routeSettings.arguments! as GameConfig
            : GameConfig.practice();
        return MaterialPageRoute<void>(
          settings: routeSettings,
          builder: (_) => GameScreen(config: config),
        );
      case history:
        return MaterialPageRoute<void>(
          settings: routeSettings,
          builder: (_) => const GameHistoryScreen(),
        );
      case settings:
        return MaterialPageRoute<void>(
          settings: routeSettings,
          builder: (_) => const SettingsScreen(),
        );
      case howToPlay:
        return MaterialPageRoute<void>(
          settings: routeSettings,
          builder: (_) => const HowToPlayScreen(),
        );
      case quiz:
        return MaterialPageRoute<void>(
          settings: routeSettings,
          builder: (_) => const QuizScreen(),
        );
      case home:
      default:
        return MaterialPageRoute<void>(
          settings: routeSettings,
          builder: (_) => const HomeScreen(),
        );
    }
  }
}
