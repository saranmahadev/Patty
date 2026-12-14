import 'dart:async';
import 'dart:convert';

import '../data/log_repository.dart';
import '../domain/log.dart';
import '../settings/app_settings.dart';
import 'widget_host.dart';
import 'widget_snapshot.dart';

/// Keeps the widgets current: publishes at start, after every change to
/// today's logs and after a setting change. Failures are ignored.
class WidgetPublisher {
  WidgetPublisher({
    required this.repo,
    required this.settings,
    required this.host,
    required this.today,
    required this.nowLocal,
    this.debounce = const Duration(milliseconds: 300),
  });

  final LogRepository repo;
  final AppSettings settings;
  final WidgetHost host;
  final String Function() today;
  final DateTime Function() nowLocal;
  final Duration debounce;

  StreamSubscription<List<Log>>? _sub;
  String? _day;
  Timer? _timer;
  bool _disposed = false;

  void start() {
    settings.addListener(_soon);
    _watch();
    _soon();
  }

  void _watch() {
    _day = today();
    _sub?.cancel();
    _sub = repo.watchDay(_day!).listen((_) => _soon(), onError: (_) {});
  }

  void _soon() {
    if (_disposed) return;
    _timer?.cancel();
    _timer = Timer(debounce, () => publishNow());
  }

  /// Builds the snapshot from the database now and hands it over.
  Future<void> publishNow() async {
    try {
      final day = today();
      if (_sub != null && day != _day) _watch();
      final logs = await repo.between(day, day);
      final snap = WidgetSnapshot.of(
        logs,
        settings,
        day: day,
        nowLocal: nowLocal(),
      );
      await host.publish(jsonEncode(snap));
    } catch (_) {
      // The widgets are optional; nothing here may stop a log.
    }
  }

  void dispose() {
    _disposed = true;
    _timer?.cancel();
    _sub?.cancel();
    settings.removeListener(_soon);
  }
}
