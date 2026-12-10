# Polish and release

Purpose: the app is usable by everyone, in both themes, and ships without network access.

- [x] POL-1 Every tab and the main sub-screens build in dark and light without errors
- [x] POL-2 The main screens meet Android's 48 dp tap target and labelled-target guidelines
- [x] POL-3 Today, Goals and Settings do not overflow at 1.5x text size
- [x] POL-4 Charts have a text alternative
- [?] POL-5 The release APK declares no forbidden permission (checked with `scripts/check_apk_permissions.sh` on the built file; not an automated test. Checked on 0.9.0: RECEIVE_BOOT_COMPLETED, VIBRATE, POST_NOTIFICATIONS, USE_BIOMETRIC, USE_FINGERPRINT, and no INTERNET)
- [x] POL-7 The release build keeps the notification icon and a reminder or Health Connect failure never stops the first screen from appearing
- [?] POL-6 Screens match the design boards in light and dark (visual check on a device)
