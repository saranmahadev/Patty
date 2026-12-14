import 'dart:async';

import 'package:patty/widgets/widget_host.dart';

/// Records what would reach the home screen and lets a test send routes.
class FakeWidgetHost implements WidgetHost {
  final published = <String>[];
  String? pending;
  bool failing = false;
  final _routes = StreamController<String>.broadcast();

  @override
  Future<void> publish(String json) async {
    if (failing) throw StateError('widget store failed');
    published.add(json);
  }

  @override
  Future<String?> takeRoute() async {
    final r = pending;
    pending = null;
    return r;
  }

  @override
  Stream<String> get routes => _routes.stream;

  void send(String route) => _routes.add(route);

  @override
  Future<void> done() async {}
}
