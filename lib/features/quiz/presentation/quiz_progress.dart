import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/providers/core_providers.dart';

/// Ids of the puzzles the player has solved, saved on the device.
class QuizProgressNotifier extends Notifier<Set<String>> {
  static const String _key = 'quiz_solved_ids';

  @override
  Set<String> build() =>
      (ref.read(sharedPreferencesProvider).getStringList(_key) ?? const [])
          .toSet();

  Future<void> markSolved(String id) async {
    if (state.contains(id)) return;
    state = {...state, id};
    await ref.read(sharedPreferencesProvider).setStringList(_key, state.toList());
  }

  Future<void> reset() async {
    state = {};
    await ref.read(sharedPreferencesProvider).remove(_key);
  }
}

final quizProgressProvider =
    NotifierProvider<QuizProgressNotifier, Set<String>>(QuizProgressNotifier.new);
