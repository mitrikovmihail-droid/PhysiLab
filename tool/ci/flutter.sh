#!/usr/bin/env bash
# Инсталира точно зададената версия на Flutter от официалното хранилище.
set -euo pipefail
git clone --quiet --depth 1 --branch "$FLUTTER_VERSION" https://github.com/flutter/flutter.git "$HOME/flutter"
echo "$HOME/flutter/bin" >> "$GITHUB_PATH"
echo "$HOME/flutter/bin/cache/dart-sdk/bin" >> "$GITHUB_PATH"
echo "JAVA_HOME=$JAVA_HOME_21_X64" >> "$GITHUB_ENV"
"$HOME/flutter/bin/flutter" config --no-analytics >/dev/null
"$HOME/flutter/bin/flutter" --version
