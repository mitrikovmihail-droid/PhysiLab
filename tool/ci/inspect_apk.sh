#!/usr/bin/env bash
# Проверява съдържанието на APK: име, разрешения, архитектури, подпис.
set -euo pipefail
apk=$1
tools=$(ls -d "$ANDROID_HOME"/build-tools/* | sort -V | tail -1)
info=$("$tools/aapt2" dump badging "$apk")
echo "$info" | grep -E "^package|^application-label:|native-code|[sS]dkVersion"
echo "$info" | grep -q "name='com.mitrikov.physilab'"
echo "$info" | grep -q "^application-label:'PhysiLab'"
# Допустимо е само вътрешното разрешение, което AndroidX добавя за самото приложение.
extra=$(echo "$info" | grep "^uses-permission" | grep -v "com.mitrikov.physilab.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION" || true)
if [ -n "$extra" ]; then echo "Ненужно разрешение: $extra"; exit 1; fi
echo "Няма искани разрешения към устройството."
certs=$("$tools/apksigner" verify --verbose --print-certs "$apk")
grep -E "^Verified using v[23] scheme|^Number of signers|certificate (DN|SHA-256 digest)" <<< "$certs"
# Само постоянният сертификат: с друг подпис Android отказва обновяването.
pin=$(tr -d '[:space:]' < "$(dirname "$0")/../../android/release-certificate.sha256")
[[ ${#pin} == 64 && "$(sed -n 's/.*certificate SHA-256 digest: //p' <<< "$certs" | sort -u)" == "$pin" ]] || { echo "APK не е подписан с постоянния ключ"; exit 1; }
{
  echo "### $(basename "$apk")"
  echo "- Размер: $(stat -c %s "$apk" | awk '{printf "%.1f MB", $1/1048576}')"
  echo "- SHA-256: \`$(sha256sum "$apk" | cut -d' ' -f1)\`"
} | tee -a "${GITHUB_STEP_SUMMARY:-/dev/null}"
# The job summary and annotations stay readable even without access to the runner logs.
if [[ "${GITHUB_ACTIONS:-}" == true ]]; then
  echo "::notice title=PhysiLab.apk::commit=$GITHUB_SHA size=$(stat -c %s "$apk") sha256=$(sha256sum "$apk" | cut -d' ' -f1)"
  "$tools/apksigner" verify --print-certs "$apk" | sed -n '/certificate SHA-256 digest:/s/^/::notice title=Signing certificate::/p'
  printf '%s\n' "$info" | sed -n -E "/^(package:|native-code:|[a-zA-Z]*[sS]dkVersion:)/s/^/::notice title=Android manifest::/p"
fi
