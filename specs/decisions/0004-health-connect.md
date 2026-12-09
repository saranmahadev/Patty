# 0004 Health Connect is not in 1.0

Status: decided, revisit after release.

Health Connect would let Patty read and write data shared with other apps. It needs a plugin, a set of health permissions and an extra privacy-policy screen, all of which widen what the app can touch. The core promise is that data stays on the device and the permission list is short. It also cannot be exercised without a device, so it would ship untested.

Decision: leave it out of 1.0. Settings shows it as an optional integration that is not part of this version. Everything else works without it, as the product spec requires. If it is added later it lives in its own module, off by default, behind a seam, and `tool/check_manifest.dart` gains its permissions only then.
