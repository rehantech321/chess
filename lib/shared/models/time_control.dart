import 'package:flutter/foundation.dart';

/// Time control configuration for timed chess matches.
@immutable
class TimeControl {
  const TimeControl({
    required this.id,
    required this.label,
    required this.subtitle,
    required this.initialDuration,
    this.increment = Duration.zero,
  });

  final String id;
  final String label;
  final String subtitle;
  final Duration? initialDuration;
  final Duration increment;

  bool get isUntimed => initialDuration == null;

  static const TimeControl blitz3 = TimeControl(
    id: 'blitz_3_0',
    label: '3 min',
    subtitle: 'Blitz',
    initialDuration: Duration(minutes: 3),
  );

  static const TimeControl blitz5 = TimeControl(
    id: 'blitz_5_0',
    label: '5 min',
    subtitle: 'Blitz',
    initialDuration: Duration(minutes: 5),
  );

  static const TimeControl rapid10 = TimeControl(
    id: 'rapid_10_0',
    label: '10 min',
    subtitle: 'Rapid',
    initialDuration: Duration(minutes: 10),
  );

  static const TimeControl rapid15Increment = TimeControl(
    id: 'rapid_15_10',
    label: '15 + 10',
    subtitle: 'Rapid',
    initialDuration: Duration(minutes: 15),
    increment: Duration(seconds: 10),
  );

  static const TimeControl untimed = TimeControl(
    id: 'untimed',
    label: 'Unlimited',
    subtitle: 'No Clock',
    initialDuration: null,
  );

  static const List<TimeControl> presets = [
    blitz3,
    blitz5,
    rapid10,
    rapid15Increment,
    untimed,
  ];

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is TimeControl &&
            runtimeType == other.runtimeType &&
            id == other.id;
  }

  @override
  int get hashCode => id.hashCode;
}
