#!/usr/bin/env bash
# Shared by the API 34 integration and release smoke checks.
a() { "${ADB_BIN:-adb}" -s emulator-5554 "$@"; }
check_offline() {
  test "$(a shell settings get global airplane_mode_on | tr -d '\r')" = 1
  test "$(a shell settings get global wifi_on | tr -d '\r')" = 0
  test "$(a shell settings get global mobile_data | tr -d '\r')" = 0
  routes=$(a shell ip route show table all)
  routes+=$'\n'$(a shell ip -6 route show table all)
  if grep -Eq '^default .*dev (wlan|rmnet|ccmni)' <<< "$routes"; then
    echo 'Active network route' >&2
    exit 1
  fi
}
go_offline() {
  a shell cmd connectivity airplane-mode enable
  a shell svc wifi disable
  a shell svc data disable
  # The emulator can store a per-subscription setting as well as the global one.
  a shell settings put global mobile_data 0
  sleep 4
  check_offline
  a shell dumpsys connectivity | grep -i 'Active default network' || true
}
