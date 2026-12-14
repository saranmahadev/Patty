import '../domain/log_type.dart';

/// Widget taps that need the app: which capture sheet to open.
class WidgetRoutes {
  const WidgetRoutes._();

  static const _known = {LogType.mood, LogType.workout, LogType.weight};

  /// `capture:<tracker>` for a known tracker, else null.
  static LogType? parse(String route) {
    if (!route.startsWith('capture:')) return null;
    final name = route.substring('capture:'.length);
    for (final t in _known) {
      if (t.name == name) return t;
    }
    return null;
  }
}
