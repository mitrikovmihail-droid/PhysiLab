#!/usr/bin/env bash
# Без постоянен ключ release изграждането трябва да спре с ясна грешка и без APK.
set -euo pipefail
unset ANDROID_KEYSTORE_PATH ANDROID_STORE_PASSWORD ANDROID_KEY_ALIAS ANDROID_KEY_PASSWORD
if flutter build apk --release 2>&1 | tee "${RUNNER_TEMP:-/tmp}/no_key.log"; then
  echo "Release APK е изграден без постоянен ключ"; exit 1
fi
grep -q "PhysiLab: няма постоянен ключ за подпис" "${RUNNER_TEMP:-/tmp}/no_key.log"
[[ -z "$(find build -name '*release*.apk' 2>/dev/null)" ]]
echo "Изграждането спря, както се очаква."
