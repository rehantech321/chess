/// Formats durations for chess clocks and completed game summaries.
abstract final class DurationFormatter {
  /// Formats a countdown clock duration as `MM:SS`, or `SS.d` under 10 seconds.
  static String formatClock(Duration duration) {
    final clamped = duration.isNegative ? Duration.zero : duration;
    if (clamped.inSeconds < 10) {
      final seconds = clamped.inSeconds;
      final tenths = (clamped.inMilliseconds % 1000) ~/ 100;
      return '00:0$seconds.$tenths';
    }

    final totalSeconds = clamped.inSeconds;
    final hours = totalSeconds ~/ 3600;
    final minutes = (totalSeconds % 3600) ~/ 60;
    final seconds = totalSeconds % 60;

    final mm = minutes.toString().padLeft(2, '0');
    final ss = seconds.toString().padLeft(2, '0');
    if (hours > 0) {
      return '$hours:$mm:$ss';
    }
    return '$mm:$ss';
  }

  /// Formats an elapsed duration as a compact human-readable label.
  static String formatElapsed(Duration duration) {
    final clamped = duration.isNegative ? Duration.zero : duration;
    final minutes = clamped.inMinutes;
    final seconds = clamped.inSeconds % 60;
    if (minutes == 0) {
      return '${seconds}s';
    }
    return '${minutes}m ${seconds.toString().padLeft(2, '0')}s';
  }
}
