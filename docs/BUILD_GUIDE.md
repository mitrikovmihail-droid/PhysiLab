# Отваряне, компилиране и инсталиране

> За 2.0 използвайте workflow_dispatch само върху claude/physilab-2.0-finish. Прегледайте подписа в задачата PhysiLab.apk. Тестовите ключове на различните машини могат да се различават. Архивирайте именуваните схеми и настройките извън приложението преди смяна на устройството. Старият 1.0 няма системния експорт. Не премахвайте инсталацията му при липса на копие.

## 1. Готовият файл от GitHub Actions

1. Влезте в GitHub (изтеглянето на артефакти изисква вход).
2. Отворете раздел **Actions** → последното успешно изпълнение на **PhysiLab**.
3. Най-долу, в **Artifacts**, изтеглете **PhysiLab.apk**.

Артефактът се пази 90 дни. След това изпълнението може да се пусне отново.

## 2. Инсталиране на телефон

1. Отворете `PhysiLab.apk` от папката с изтеглени файлове.
2. Android ще поиска разрешение за инсталиране от този източник (браузър или файлов мениджър). Разрешете го само за случая.
3. Натиснете **Инсталиране**. Ако Play Protect предупреди за непознат разработчик, причината е тестовият подпис.

Изисква се Android 7.0 (API 24) или по-нов. Приложението не иска разрешения и не ползва интернет.

> **Подпис.** Файлът е с автоматично създаден тестов ключ и **не е** окончателна версия за Google Play. При всяко изграждане на сървъра ключът е различен, затова нова версия не може да се инсталира върху старата: първо деинсталирайте предишната. Това изтрива запазените схеми и настройки.

## 3. Необходими инструменти

| Инструмент | Версия, с която е проверено |
|---|---|
| Flutter | 3.50.4 (Dart 3.14.4) |
| JDK | 21 |
| Android SDK | платформа 36, build-tools 36.0.0 |
| Gradle, Android Gradle Plugin, Kotlin | 9.5.0, 9.3.1, 2.4.20 – изтеглят се автоматично |

Проверка: `flutter doctor`.

## 4. Android Studio

1. Инсталирайте Android Studio и от **Settings → Plugins** добавете **Flutter** (добавката Dart се инсталира с нея).
2. **File → Open** и изберете основната папка на проекта (тази с `pubspec.yaml`), а не `android/`.
3. Ако бъде поискан път до Flutter SDK: **Settings → Languages & Frameworks → Flutter**.
4. В терминала: `flutter pub get`.
5. Изберете устройство (телефон с включен режим за разработчици или емулатор) и натиснете **Run**.

## 5. Команди

```bash
flutter pub get
flutter run                      # стартиране на свързано устройство
flutter analyze                  # статичен анализ
flutter test -j 4                # всички тестове, около две минути
flutter test integration_test/app_test.dart -d <устройство>
flutter build apk --release      # build/app/outputs/flutter-apk/app-release.apk
```

Кодът се форматира с ред до 150 знака: `dart format -l 150 lib test tool integration_test`.

След промяна в каталога документите се обновяват с `flutter test tool/docs.dart`.

## 6. Собствен ключ за публикуване

Ключът и паролите не бива да попадат в хранилището.

1. Създайте ключ извън папката на проекта:

   ```bash
   keytool -genkey -v -keystore ~/physilab.jks -keyalg RSA -keysize 4096 -validity 10000 -alias physilab
   ```

2. Създайте `android/key.properties` (файлът е изключен от Git чрез `android/.gitignore`) с `storeFile`, `storePassword`, `keyAlias`, `keyPassword`.
3. В `android/app/build.gradle.kts` добавете `signingConfigs { create("release") { … } }`, който чете този файл, и го задайте в `buildTypes.release`.
4. `flutter build appbundle --release` създава файл за Google Play.

Пазете резервно копие на ключа: без него приложението не може да се обновява.

## 7. iOS и Windows

Кодът на Dart не използва нищо специфично за Android, но папките за другите платформи не са създадени и приложението **не е изпробвано** там. Добавят се с:

```bash
flutter create --platforms=ios,windows .
```

За iOS е нужен Mac с Xcode, а за Windows – Visual Studio с пакета „Desktop development with C++“.

## 8. Ако изграждането не успее

- `Received status code 429` – Maven Central временно ограничава заявките. Пуснете командата отново след няколко минути; изтегленото се пази.
- Недостиг на памет – намалете `-Xmx8G` в `android/gradle.properties`.
- Стари файлове – `flutter clean`, после `flutter pub get`.
