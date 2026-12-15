import 'package:chess/features/gameplay/presentation/widgets/game_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('loading overlay counts up, holds below the next stage, '
      'and finishes at 100%', (tester) async {
    final progress = ValueNotifier<double>(0);
    var finished = false;
    await tester.pumpWidget(
      MaterialApp(
        home: BoardLoadingOverlay(
          progress: progress,
          onFinished: () => finished = true,
        ),
      ),
    );
    expect(find.text('0%'), findsOneWidget);

    // Stage reached: the counter catches up to it.
    progress.value = 0.55;
    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    final shown = int.parse(
      tester
          .widget<Text>(find.textContaining('%'))
          .data!
          .replaceAll('%', ''),
    );
    expect(shown, greaterThanOrEqualTo(50));
    expect(shown, lessThan(100));
    expect(finished, isFalse);

    // Board drawn: reaches 100% and fades out.
    progress.value = 1;
    for (var i = 0; i < 120; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    await tester.pumpAndSettle();
    expect(finished, isTrue);
  });
}
