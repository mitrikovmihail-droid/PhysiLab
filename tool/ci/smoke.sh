#!/usr/bin/env bash
# Инсталира крайния APK в самолетен режим, стартира го и проверява, че работи.
set -euo pipefail
apk=$1; id=com.mitrikov.physilab
a() { adb -s emulator-5554 "$@"; }
a shell cmd connectivity airplane-mode enable || true
a install -r "$apk"
a logcat -c
a shell am start -W -n "$id/.MainActivity"
sleep 12
a exec-out screencap -p > dist/01_start.png
pid=$(a shell pidof "$id" | tr -d '\r')
[ -n "$pid" ] || { a logcat -d | tail -80; echo "Приложението е спряло"; exit 1; }
if a logcat -d | grep -E "FATAL EXCEPTION|E/flutter|E flutter"; then exit 1; fi
a shell dumpsys meminfo "$id" | grep -E "TOTAL( PSS)?:?" | head -2
echo "Приложението работи (процес $pid)."
