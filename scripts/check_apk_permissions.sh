#!/usr/bin/env bash
# Lists the permissions a built APK declares and fails on a forbidden one.
# Usage: scripts/check_apk_permissions.sh path/to/app-release.apk
set -euo pipefail
apk="${1:?apk path}"
aapt2="$(ls "${ANDROID_HOME:-/opt/android}"/build-tools/*/aapt2 2>/dev/null | tail -1)"
perms="$("$aapt2" dump permissions "$apk" | sed -n "s/^uses-permission: name='\(.*\)'.*/\1/p")"
echo "$perms"
bad=0
for p in INTERNET ACCESS_NETWORK_STATE ACCESS_FINE_LOCATION ACCESS_COARSE_LOCATION READ_CONTACTS READ_SMS READ_CALL_LOG CAMERA RECORD_AUDIO SCHEDULE_EXACT_ALARM USE_EXACT_ALARM REQUEST_IGNORE_BATTERY_OPTIMIZATIONS; do
  if echo "$perms" | grep -q "\.$p\$"; then echo "FORBIDDEN: $p"; bad=1; fi
done
for p in $(echo "$perms" | grep "permission.health\."); do
  case "$p" in
    android.permission.health.READ_WEIGHT|android.permission.health.WRITE_WEIGHT|android.permission.health.READ_BODY_FAT|android.permission.health.WRITE_BODY_FAT|android.permission.health.READ_HYDRATION|android.permission.health.WRITE_HYDRATION|android.permission.health.READ_SLEEP|android.permission.health.WRITE_SLEEP|android.permission.health.READ_EXERCISE|android.permission.health.WRITE_EXERCISE|android.permission.health.READ_DISTANCE|android.permission.health.WRITE_DISTANCE|android.permission.health.READ_NUTRITION|android.permission.health.WRITE_NUTRITION) ;;
    *) echo "FORBIDDEN: $p"; bad=1 ;;
  esac
done
if echo "$perms" | grep -q "AD_ID"; then echo "FORBIDDEN: AD_ID"; bad=1; fi
exit $bad
