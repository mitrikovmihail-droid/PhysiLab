#!/usr/bin/env bash
# Проверява постоянния ключ преди бавните стъпки: файл, пароли, alias и отпечатък.
source "$(dirname "$0")/keystore.sh"
pin_file=android/release-certificate.sha256
if ! cert=$(LC_ALL=C keytool -list -v -keystore "$ANDROID_KEYSTORE_PATH" -storepass:env ANDROID_STORE_PASSWORD -alias "$ANDROID_KEY_ALIAS" 2>/dev/null); then
  echo "::error title=Ключът не се отваря::Проверете ANDROID_KEYSTORE_BASE64, ANDROID_STORE_PASSWORD и ANDROID_KEY_ALIAS"
  exit 1
fi
if ! LC_ALL=C keytool -certreq -keystore "$ANDROID_KEYSTORE_PATH" -storepass:env ANDROID_STORE_PASSWORD \
  -alias "$ANDROID_KEY_ALIAS" -keypass:env ANDROID_KEY_PASSWORD >/dev/null 2>&1; then
  echo "::error title=Частният ключ не се отваря::Проверете ANDROID_KEY_PASSWORD"
  exit 1
fi
grep -E "Subject Public Key Algorithm|Valid from" <<< "$cert"
sha=$(sed -n 's/.*SHA256: *//p' <<< "$cert" | head -1 | tr -d ':' | tr 'A-F' 'a-f')
pin=
if [[ -f "$pin_file" ]]; then pin=$(tr -d "[:space:]" < "$pin_file"); fi
if [[ "$sha" != "$pin" ]]; then
  echo "::error title=Друг сертификат::SHA-256 на ключа е $sha, а в $pin_file е записан „$pin“. С друг ключ обновяването е невъзможно."
  exit 1
fi
echo "::notice title=Permanent key::SHA-256 $sha"
