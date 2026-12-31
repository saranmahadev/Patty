import 'package:flutter/services.dart';

/// Where site/privacy.html is published.
const privacyPolicyAddress = 'patty.saranmahadev.in/privacy.html';

const _channel = MethodChannel('patty/links');

/// Opens the policy in the phone's browser; Patty has no network permission.
/// False when nothing on the phone can open it.
Future<bool> openPrivacyPolicy() async {
  try {
    return await _channel.invokeMethod<bool>('openPrivacyPolicy') ?? false;
  } on PlatformException {
    return false;
  } on MissingPluginException {
    return false;
  }
}
