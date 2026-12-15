import 'package:chess/core/constants/app_constants.dart';
import 'package:chess/features/chessboard/domain/board_theme.dart';
import 'package:chess/features/settings/presentation/settings_provider.dart';
import 'package:chess/features/settings/presentation/settings_screen.dart';
import 'package:chess/shared/models/board_style.dart';
import 'package:chess/shared/providers/core_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('stored board style parses, unknown values fall back to walnut', () {
    expect(BoardStyle.fromName('marble'), BoardStyle.marble);
    expect(BoardStyle.fromName('midnight'), BoardStyle.midnight);
    expect(BoardStyle.fromName(null), BoardStyle.walnut);
    expect(BoardStyle.fromName('nope'), BoardStyle.walnut);
    for (final style in BoardStyle.values) {
      expect(BoardTheme.forStyle(style).name, isNotEmpty);
    }
  });

  testWidgets('choosing a board style in Settings saves it', (tester) async {
    tester.view.physicalSize = const Size(500, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: SettingsScreen()),
      ),
    );
    expect(container.read(settingsProvider).boardStyle, BoardStyle.walnut);
    for (final style in BoardStyle.values) {
      expect(find.text(style.label), findsOneWidget);
    }

    await tester.tap(find.text('Marble'));
    await tester.pumpAndSettle();
    expect(container.read(settingsProvider).boardStyle, BoardStyle.marble);
    expect(prefs.getString(AppConstants.prefBoardStyle), 'marble');
  });
}
