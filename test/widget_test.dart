import 'package:dartchess/dartchess.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:chess/app/app.dart';
import 'package:chess/core/constants/app_constants.dart';
import 'package:chess/core/utilities/duration_formatter.dart';
import 'package:chess/features/chess_engine/domain/chess_engine_service.dart';
import 'package:chess/features/chessboard/presentation/widgets/board_square.dart';
import 'package:chess/features/chessboard/presentation/widgets/chess_board_widget.dart';
import 'package:chess/features/chessboard/presentation/widgets/chess_piece_widget.dart';
import 'package:chess/features/gameplay/domain/game_rules_service.dart';
import 'package:chess/features/game_history/data/game_history_repository.dart';
import 'package:chess/features/game_history/domain/game_record.dart';
import 'package:chess/features/gameplay/presentation/widgets/game_ui.dart';
import 'package:chess/features/home/presentation/home_screen.dart';
import 'package:chess/features/quiz/domain/puzzles.dart';
import 'package:chess/features/splash/splash_screen.dart';
import 'package:chess/shared/models/ai_difficulty.dart';
import 'package:chess/shared/providers/core_providers.dart';

class _TestChessEngineService implements ChessEngineService {
  _TestChessEngineService({this.delay = Duration.zero});

  final Duration delay;

  @override
  Future<void> initialize() async {}

  @override
  Future<String?> getBestMove({
    required String fen,
    required AiDifficulty difficulty,
  }) async {
    if (delay > Duration.zero) {
      await Future<void>.delayed(delay);
    }
    final pos = Chess.fromSetup(Setup.parseFen(fen));
    final legal = makeLegalMoves(pos);
    for (final entry in legal.entries) {
      if (entry.value.isNotEmpty) {
        return NormalMove(from: entry.key, to: entry.value.first).uci;
      }
    }
    return null;
  }

  @override
  Future<void> stop() async {}

  @override
  Future<void> dispose() async {}
}

class _InMemoryHistory implements GameHistoryRepository {
  final List<GameRecord> _games = [];
  int _nextId = 1;

  @override
  Future<int> insert(GameRecord r) async {
    final id = _nextId++;
    _games.add(GameRecord.fromMap({...r.toMap(), 'id': id}));
    return id;
  }

  @override
  Future<void> update(int id, GameRecord r) async {
    _games.removeWhere((g) => g.id == id);
    _games.add(GameRecord.fromMap({...r.toMap(), 'id': id}));
  }

  @override
  Future<List<GameRecord>> all() async => List.of(_games.reversed);

  @override
  Future<void> delete(int id) async => _games.removeWhere((g) => g.id == id);

  @override
  Future<void> clear() async => _games.clear();
}

Future<SharedPreferences> _pumpApp(
  WidgetTester tester, {
  Size surfaceSize = const Size(412, 915),
  ChessEngineService? engineOverride,
}) async {
  // The 3D board needs a GPU, which widget tests do not have; gameplay is
  // exercised through the 2D board, which shares the same controller.
  SharedPreferences.setMockInitialValues({AppConstants.prefUse3DBoard: false});
  final prefs = await SharedPreferences.getInstance();
  tester.view.physicalSize = surfaceSize;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        chessEngineServiceProvider.overrideWithValue(
          engineOverride ?? _TestChessEngineService(),
        ),
        // sqflite's platform plugin is unavailable in widget tests.
        gameHistoryRepositoryProvider.overrideWithValue(_InMemoryHistory()),
      ],
      child: const ChessApp(showSplash: false),
    ),
  );
  await tester.pumpAndSettle();
  return prefs;
}

void main() {
  testWidgets('All 12 custom PNG piece assets load from asset bundle', (
    WidgetTester tester,
  ) async {
    for (final side in Side.values) {
      for (final role in Role.values) {
        final path = AppConstants.pieceAssetPath(side, role);
        final data = await rootBundle.load(path);
        expect(data.lengthInBytes, greaterThan(0), reason: 'Missing $path');
      }
    }
  });

  testWidgets('Home screen displays all 5 destinations', (
    WidgetTester tester,
  ) async {
    await _pumpApp(tester);

    expect(find.text('Play'), findsOneWidget);
    expect(find.text('Play with Friend'), findsOneWidget);
    expect(find.text('Practice'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Game History'), 200);
    expect(find.text('Game History'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Settings'), 200);
    expect(find.text('Settings'), findsOneWidget);
  });

  testWidgets(
    'Play vs Computer launches wooden chessboard and makes AI opening move as White',
    (WidgetTester tester) async {
      await _pumpApp(
        tester,
        engineOverride: _TestChessEngineService(
          delay: const Duration(milliseconds: 80),
        ),
      );

      await tester.tap(find.text('Play'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Black'));
      await tester.tap(find.text('Expert'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Start Match'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 20));

      expect(find.byType(BoardSquare), findsNWidgets(64));
      expect(find.byType(ChessPieceWidget), findsNWidgets(32));
      expect(find.text('Computer'), findsOneWidget);
      expect(find.text('You'), findsOneWidget);
      // The computer's card shows a thinking spinner while it searches.
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      await tester.pumpAndSettle();
      _expectTurn(tester, Side.black);
    },
  );

  testWidgets(
    'Chessboard supports selection, legal move highlight, move, and flip in landscape',
    (WidgetTester tester) async {
      await _pumpApp(tester, surfaceSize: const Size(900, 600));

      await tester.tap(find.text('Practice'));
      await tester.pumpAndSettle();

      expect(find.byType(BoardSquare), findsNWidgets(64));
      expect(find.byType(ChessPieceWidget), findsNWidgets(32));
      _expectTurn(tester, Side.white);

      await tester.tap(
        find.byKey(const ValueKey('square_e2')),
        warnIfMissed: false,
      );
      await tester.pumpAndSettle();

      final e4SquareBefore = tester.widget<BoardSquare>(
        find.byKey(const ValueKey('square_e4')),
      );
      expect(e4SquareBefore.isLegalTarget, isTrue);

      await tester.tap(find.byKey(const ValueKey('square_e4')));
      await tester.pumpAndSettle();

      _expectTurn(tester, Side.black);
      final e4SquareAfter = tester.widget<BoardSquare>(
        find.byKey(const ValueKey('square_e4')),
      );
      expect(e4SquareAfter.isLastMove, isTrue);

      await tester.tap(find.byTooltip('Flip Board').first);
      await tester.pumpAndSettle();
      expect(find.byType(BoardSquare), findsNWidgets(64));

      // Undo restores White to move.
      await tester.tap(find.byTooltip('Undo Move'));
      await tester.pumpAndSettle();
      _expectTurn(tester, Side.white);
    },
  );

  testWidgets('Restart and Resign require confirmation dialogs', (
    WidgetTester tester,
  ) async {
    await _pumpApp(tester);

    await tester.tap(find.text('Play with Friend'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start Match'));
    await tester.pumpAndSettle();

    await tester.tap(
      find.byKey(const ValueKey('square_e2')),
      warnIfMissed: false,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('square_e4')));
    await tester.pumpAndSettle();

    // Tap Restart -> Cancel leaves move intact.
    await tester.tap(find.byTooltip('Restart Game'));
    await tester.pumpAndSettle();
    expect(find.text('Restart Match?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    _expectTurn(tester, Side.black);

    // Tap Resign -> Confirm ends game with White winning.
    await tester.tap(find.byTooltip('Resign'));
    await tester.pumpAndSettle();
    expect(find.text('Resign Match?'), findsOneWidget);
    await tester.tap(find.text('Resign').last);
    await tester.pumpAndSettle();
    expect(find.text('Game Over'), findsOneWidget);
    expect(find.text('White wins by resignation'), findsWidgets);
  });

  testWidgets('Two-Player mode supports auto-flip and Move History sheet', (
    WidgetTester tester,
  ) async {
    // Landscape: the move list sits beside the board.
    await _pumpApp(tester, surfaceSize: const Size(900, 600));

    await tester.tap(find.text('Play with Friend'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rotate Board After Move'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start Match'));
    await tester.pumpAndSettle();

    expect(
      tester
          .widget<ChessBoardWidget>(find.byType(ChessBoardWidget))
          .orientation,
      Side.white,
    );

    await tester.tap(
      find.byKey(const ValueKey('square_e2')),
      warnIfMissed: false,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('square_e4')));
    await tester.pumpAndSettle();

    // Orientation flipped to Black for Player 2's turn.
    _expectTurn(tester, Side.black);
    expect(
      tester
          .widget<ChessBoardWidget>(find.byType(ChessBoardWidget))
          .orientation,
      Side.black,
    );

    // Tapping the move strip opens the full Move History bottom sheet.
    await tester.tap(find.text('1. e4'));
    await tester.pumpAndSettle();
    expect(find.text('Move History'), findsOneWidget);
    expect(find.text('1 ply'), findsOneWidget);
  });

  testWidgets('Settings screen persists sound, animations, and board options', (
    WidgetTester tester,
  ) async {
    final prefs = await _pumpApp(tester, surfaceSize: const Size(900, 700));

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();

    expect(find.text('Audio & Motion'), findsOneWidget);
    await tester.tap(find.text('Sound Effects'));
    await tester.tap(find.text('Piece & UI Animations'));
    await tester.pumpAndSettle();

    expect(prefs.getBool(AppConstants.prefSoundEnabled), isFalse);
    expect(prefs.getBool(AppConstants.prefAnimationsEnabled), isFalse);
  });

  testWidgets('Splash shows only the logo, then replaces itself with Home', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      AppConstants.prefUse3DBoard: false,
    });
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          chessEngineServiceProvider.overrideWithValue(
            _TestChessEngineService(),
          ),
          gameHistoryRepositoryProvider.overrideWithValue(_InMemoryHistory()),
        ],
        child: const ChessApp(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 1500));
    expect(find.byType(SplashScreen), findsOneWidget);
    // Logo only: no text on the splash.
    expect(find.byType(Text), findsNothing);
    expect(find.byType(Image), findsWidgets);

    // Past the minimum duration (and the precache timeout) Home takes over.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.byType(SplashScreen), findsNothing);
    expect(find.byType(HomeScreen), findsOneWidget);
    // Home replaced the splash rather than stacking on a second Home.
    expect(
      Navigator.of(tester.element(find.byType(HomeScreen))).canPop(),
      isFalse,
    );
  });

  testWidgets('Game History route opens cleanly', (WidgetTester tester) async {
    await _pumpApp(tester, surfaceSize: const Size(900, 700));

    await tester.tap(find.text('Game History'));
    await tester.pumpAndSettle();
    expect(find.text('No Saved Games Yet'), findsOneWidget);
  });

  testWidgets('How to Play animates lessons and pages through them', (
    WidgetTester tester,
  ) async {
    await _pumpApp(tester, surfaceSize: const Size(900, 1400));

    await tester.tap(find.text('How to Play'));
    await tester.pumpAndSettle();
    expect(find.text('The Board'), findsOneWidget);

    await tester.pump(const Duration(seconds: 3)); // demo advances
    await tester.tap(find.byTooltip('Next'));
    await tester.pumpAndSettle();
    expect(find.text('King'), findsOneWidget);
    expect(find.text('One square in any direction.'), findsOneWidget);
  });

  testWidgets('Quiz: a wrong move is rejected, the mating move solves it', (
    WidgetTester tester,
  ) async {
    await _pumpApp(tester, surfaceSize: const Size(900, 1400));

    await tester.tap(find.text('Quiz'));
    await tester.pumpAndSettle();
    expect(find.text('0 / ${Puzzles.all.length}'), findsOneWidget);

    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('Puzzle 1'), findsOneWidget);
    expect(find.text('White to move'), findsOneWidget);

    Future<void> tapSquare(String name) async {
      await tester.tap(find.byKey(ValueKey('square_$name')));
      await tester.pump();
    }

    // Puzzle 1 is a back-rank mate: Ra8#. Ra7 is not mate.
    await tapSquare('a1');
    await tapSquare('a7');
    expect(find.text('Try again'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1)); // board resets

    await tapSquare('a1');
    await tapSquare('a8');
    await tester.pumpAndSettle();
    expect(find.text('Solved!'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('1 / ${Puzzles.all.length}'), findsOneWidget);
  });

  test(
    'GameRulesService validates initial moves and checkmate via dartchess',
    () {
      const rules = GameRulesService();
      var pos = rules.createInitialPosition();

      expect(pos.turn, Side.white);
      final initialMoves = rules.legalMovesBySquare(pos);
      expect(initialMoves[Square.e2], containsAll([Square.e3, Square.e4]));

      const sequence = [
        NormalMove(from: Square.e2, to: Square.e4),
        NormalMove(from: Square.e7, to: Square.e5),
        NormalMove(from: Square.f1, to: Square.c4),
        NormalMove(from: Square.b8, to: Square.c6),
        NormalMove(from: Square.d1, to: Square.h5),
        NormalMove(from: Square.g8, to: Square.f6),
        NormalMove(from: Square.h5, to: Square.f7),
      ];

      String lastSan = '';
      for (final move in sequence) {
        final (nextPos, san) = rules.applyMove(pos, move);
        pos = nextPos;
        lastSan = san;
      }

      expect(lastSan, 'Qxf7#');
      expect(pos.isCheckmate, isTrue);
      expect(pos.outcome?.winner, Side.white);
    },
  );

  test('DurationFormatter formats clocks and elapsed game durations', () {
    expect(DurationFormatter.formatClock(const Duration(minutes: 5)), '05:00');
    expect(
      DurationFormatter.formatClock(
        const Duration(seconds: 9, milliseconds: 400),
      ),
      '00:09.4',
    );
    expect(
      DurationFormatter.formatElapsed(const Duration(minutes: 3, seconds: 5)),
      '3m 05s',
    );
  });
}

/// Whose turn it is, as shown by the running (gold-outlined) clock.
void _expectTurn(WidgetTester tester, Side side) {
  final running = tester
      .widgetList<ClockPill>(find.byType(ClockPill))
      .where((pill) => pill.active)
      .map((pill) => pill.side);
  expect(running, [side]);
}
