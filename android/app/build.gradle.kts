plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Постоянен подпис на release. Стойностите идват само от средата и не се пишат в проекта.
// Липсва ли някоя, изграждането спира: преминаване към тестовия Debug ключ няма.
val signingEnv =
    listOf("ANDROID_KEYSTORE_PATH", "ANDROID_STORE_PASSWORD", "ANDROID_KEY_ALIAS", "ANDROID_KEY_PASSWORD")
        .associateWith { providers.environmentVariable(it).orNull.orEmpty() }

android {
    namespace = "com.mitrikov.physilab"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.mitrikov.physilab"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    // Компресирани библиотеки: файлът за изтегляне е над два пъти по-малък.
    packaging {
        jniLibs {
            useLegacyPackaging = true
        }
    }

    signingConfigs {
        create("release") {
            storeFile = signingEnv.getValue("ANDROID_KEYSTORE_PATH").takeIf { it.isNotBlank() }?.let { file(it) }
            storePassword = signingEnv.getValue("ANDROID_STORE_PASSWORD")
            keyAlias = signingEnv.getValue("ANDROID_KEY_ALIAS")
            keyPassword = signingEnv.getValue("ANDROID_KEY_PASSWORD")
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("release")
        }
    }
}

gradle.taskGraph.whenReady {
    if (allTasks.none { it.project == project && it.name == "preReleaseBuild" }) return@whenReady
    val missing = signingEnv.filterValues { it.isBlank() }.keys
    if (missing.isNotEmpty()) {
        throw GradleException("PhysiLab: няма постоянен ключ за подпис. Липсват: ${missing.joinToString()}. Вижте docs/RELEASE_ANDROID.md.")
    }
    if (!file(signingEnv.getValue("ANDROID_KEYSTORE_PATH")).isFile) {
        throw GradleException("PhysiLab: ANDROID_KEYSTORE_PATH не сочи към съществуващ файл. Вижте docs/RELEASE_ANDROID.md.")
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}
