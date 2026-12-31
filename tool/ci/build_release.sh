#!/usr/bin/env bash
# Изгражда подписан APK. build_release.sh [предишен.apk]
# versionCode = числото след „+“ в pubspec.yaml + поредния номер на изпълнението в GitHub.
# Без предишен APK се изгражда и междинен файл с предходния versionCode – само за проверката на обновяването.
source "$(dirname "$0")/keystore.sh"
previous=${1:-}
version=$(sed -n 's/^version: *//p' pubspec.yaml)
code=$((${version#*+} + GITHUB_RUN_NUMBER))
aapt=$(ls -d "$ANDROID_HOME"/build-tools/* | sort -V | tail -1)/aapt2
export GRADLE_OPTS="-Dorg.gradle.daemon=false"  # Gradle не остава в паметта с паролите
build() {
  flutter build apk --release --build-number "$1"
  cp build/app/outputs/flutter-apk/app-release.apk "$2"
}
mkdir -p dist
if [[ -f "$previous" ]]; then
  old=$("$aapt" dump badging "$previous" | sed -n "s/^package:.* versionCode='\([0-9]*\)'.*/\1/p")
  if ((code <= old)); then
    echo "::error title=versionCode::Новият $code не е по-голям от публикувания $old. Пуснете ново изпълнение, не повторение. При нулиран брояч увеличете числото след „+“ в pubspec.yaml."
    exit 1
  fi
else
  build $((code - 1)) dist/previous.apk
fi
build "$code" dist/PhysiLab.apk
echo "versionCode $code"
