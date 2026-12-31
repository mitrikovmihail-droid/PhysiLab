#!/usr/bin/env bash
# Стартира Android емулатор без екран и изчаква пълното му зареждане.
# emulator.sh <API> <default|google_apis>
set -euo pipefail
api=$1; pkg="system-images;android-$api;$2;x86_64"
bin="$ANDROID_HOME/cmdline-tools/latest/bin"
# Достъп до хардуерната виртуализация на сървъра.
echo 'KERNEL=="kvm", GROUP="kvm", MODE="0666", OPTIONS+="static_node=kvm"' | sudo tee /etc/udev/rules.d/99-kvm.rules >/dev/null
sudo udevadm control --reload-rules && sudo udevadm trigger --name-match=kvm
yes | "$bin/sdkmanager" --licenses >/dev/null || true
"$bin/sdkmanager" --install emulator platform-tools "$pkg" >/dev/null
export ANDROID_AVD_HOME="$HOME/.android/avd"; mkdir -p "$ANDROID_AVD_HOME"
echo no | "$bin/avdmanager" create avd --force -n test -k "$pkg" -d pixel >/dev/null
nohup "$ANDROID_HOME/emulator/emulator" -avd test -port 5554 -no-window -no-audio -no-boot-anim -no-snapshot \
  -gpu swiftshader_indirect -memory 3072 -cores 4 >"$RUNNER_TEMP/emulator.log" 2>&1 &
adb="$ANDROID_HOME/platform-tools/adb"
echo "$ANDROID_HOME/platform-tools" >> "$GITHUB_PATH"
if ! timeout 420 "$adb" -s emulator-5554 wait-for-device shell 'while [ "$(getprop sys.boot_completed | tr -d "\r")" != 1 ]; do sleep 2; done'; then
  tail -50 "$RUNNER_TEMP/emulator.log"; exit 1
fi
# При API 24 adbd понякога се рестартира веднага след зареждането. Продължаваме
# едва след пет последователни успешни отговора; иначе стъпката се проваля.
ok=0
for _ in $(seq 60); do
  if [[ -n "$(timeout 10 "$adb" -s emulator-5554 shell getprop ro.build.version.sdk 2>/dev/null | tr -d '\r')" ]]; then ok=$((ok + 1)); else ok=0; fi
  [[ $ok -ge 5 ]] && break
  sleep 2
done
[[ $ok -ge 5 ]] || { tail -50 "$RUNNER_TEMP/emulator.log"; echo "Емулаторът не отговаря стабилно"; exit 1; }
for k in window_animation_scale transition_animation_scale animator_duration_scale; do
  "$adb" -s emulator-5554 shell settings put global $k 0
done
"$adb" -s emulator-5554 shell input keyevent 82
echo "Android $("$adb" -s emulator-5554 shell getprop ro.build.version.release) е готов"
if [[ "$api" == 34 ]]; then
  source "$(dirname "$0")/offline.sh"
  ADB_BIN="$adb" go_offline
fi
