#!/usr/bin/env bash
# Инсталира крайния APK в самолетен режим, стартира го и проверява, че работи.
set -euo pipefail
apk=$1; id=com.mitrikov.physilab
a() { adb -s emulator-5554 "$@"; }
a shell cmd connectivity airplane-mode enable
a shell svc wifi disable
a shell svc data disable
check_offline() {
  test "$(a shell settings get global airplane_mode_on | tr -d '\r')" = 1
  test "$(a shell settings get global wifi_on | tr -d '\r')" = 0
  test "$(a shell settings get global mobile_data | tr -d '\r')" = 0
  routes=$(a shell ip route show table all)
  if grep -Eq '^default .*dev (wlan|rmnet|ccmni)' <<< "$routes"; then
    echo 'Active network route' >&2
    exit 1
  fi
}
sleep 3
check_offline
a install -r "$apk"
a shell am force-stop "$id"
a logcat -c
a shell am start -W -n "$id/.MainActivity"
sleep 12
check_offline
a exec-out screencap -p > dist/01_start.png
pid=$(a shell pidof "$id" | tr -d '\r')
[ -n "$pid" ] || { a logcat -d | tail -80; echo "Приложението е спряло"; exit 1; }
if a logcat -d | grep -E "FATAL EXCEPTION|E/flutter|E flutter"; then exit 1; fi
a shell dumpsys meminfo "$id" | grep -E "TOTAL( PSS)?:?" | head -2
echo "Приложението работи (процес $pid)."
