import 'dart:async';

import 'package:flutter/services.dart';

/// The only door to the home screen widgets. The real one talks to the
/// Kotlin layer; tests use a fake, so every rule is checked without a phone.
abstract class WidgetHost {
  /// Hands the widgets their latest snapshot (JSON). The widgets redraw.
  Future<void> publish(String json);

  /// A route a widget tap left behind (`capture:mood`, ...), taken once.
  Future<String?> takeRoute();

  /// Routes from widget taps while the app is already open.
  Stream<String> get routes;

  /// Tells the background engine its work is finished.
  Future<void> done();
}

class ChannelWidgetHost implements WidgetHost {
  ChannelWidgetHost([MethodChannel? channel])
    : _c = channel ?? const MethodChannel('patty/widgets') {
    _c.setMethodCallHandler((call) async {
      if (call.method == 'route' && call.arguments is String) {
        _routes.add(call.arguments as String);
      }
      return null;
    });
  }

  final MethodChannel _c;
  final _routes = StreamController<String>.broadcast();

  @override
  Stream<String> get routes => _routes.stream;

  @override
  Future<void> publish(String json) async {
    try {
      await _c.invokeMethod<void>('publish', json);
    } on PlatformException {
      // A widget that cannot redraw never blocks a log.
    } on MissingPluginException {
      // Not on Android.
    }
  }

  @override
  Future<String?> takeRoute() async {
    try {
      return await _c.invokeMethod<String>('takeRoute');
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  @override
  Future<void> done() async {
    try {
      await _c.invokeMethod<void>('done');
    } on PlatformException {
      // Nothing to tell.
    } on MissingPluginException {
      // Not on Android.
    }
  }
}
