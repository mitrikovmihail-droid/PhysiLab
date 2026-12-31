# Постоянният ключ от GitHub Secrets. Зарежда се със `source` само в доверените стъпки.
# Файлът съществува единствено докато трае стъпката. Стойности не се извеждат.
set -euo pipefail
missing=()
for v in ANDROID_KEYSTORE_BASE64 ANDROID_STORE_PASSWORD ANDROID_KEY_ALIAS ANDROID_KEY_PASSWORD; do
  [[ -n "${!v:-}" ]] || missing+=("$v")
done
if ((${#missing[@]})); then
  echo "::error title=Няма постоянен ключ::Липсват GitHub Secrets: ${missing[*]}. Компилацията спира. Вижте docs/RELEASE_ANDROID.md"
  exit 1
fi
umask 077
key_dir=$(mktemp -d)
trap 'rm -rf "$key_dir"' EXIT
export ANDROID_KEYSTORE_PATH="$key_dir/release.jks"
# Допускат се нови редове и заглавията, които certutil добавя в Windows.
if ! sed '/^-----/d' <<< "$ANDROID_KEYSTORE_BASE64" | tr -d '[:space:]' | base64 -d > "$ANDROID_KEYSTORE_PATH" 2>/dev/null; then
  echo "::error title=Повреден ключ::ANDROID_KEYSTORE_BASE64 не е валиден Base64"
  exit 1
fi
unset ANDROID_KEYSTORE_BASE64
