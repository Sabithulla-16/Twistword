import java.util.Base64

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.twistword.app"
    compileSdk = 36
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.twistword.app"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = 24
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        val admobAppId =
            (project.findProperty("ADMOB_APP_ID") as String?)?.takeIf { it.isNotBlank() }
                ?: "ca-app-pub-3940256099942544~3347511713"
        manifestPlaceholders["admobAppId"] = admobAppId
    }

    buildTypes {
        release {
            // TODO: Add your own signing config for the release build.
            // Signing with the debug keys for now, so `flutter run --release` works.
            signingConfig = signingConfigs.getByName("debug")
        }
    }
}

// Fail release builds loudly if real AdMob IDs are missing.
// Debug and profile builds keep using Google's official test IDs.
val testAdmobAppId = "ca-app-pub-3940256099942544~3347511713"
gradle.taskGraph.whenReady {
    val buildingRelease = allTasks.any { task ->
        val name = task.name.lowercase()
        name.contains("release") && (
            name.contains("assemble") ||
                name.contains("bundle") ||
                name.contains("package") ||
                name.contains("process") && name.contains("manifest") ||
                name.contains("compile") && name.contains("dart")
            )
    }
    if (!buildingRelease) return@whenReady

    val appId = (project.findProperty("ADMOB_APP_ID") as String?)?.trim().orEmpty()
    if (appId.isEmpty() || appId == testAdmobAppId) {
        throw GradleException(
            "Release build requires a real ADMOB_APP_ID Gradle property (not empty or Google's test ID).\n" +
                "Pass -PADMOB_APP_ID=ca-app-pub-XXXX~YYYY or set ADMOB_APP_ID in ~/.gradle/gradle.properties.\n" +
                "Example:\n" +
                "  flutter build appbundle --release -PADMOB_APP_ID=ca-app-pub-XXXX~YYYY " +
                "--dart-define=ADMOB_REWARDED_ANDROID=ca-app-pub-XXXX/ZZZZ"
        )
    }

    val rawDartDefines = (project.findProperty("dart-defines") as String?)?.trim().orEmpty()
    val decodedDefines = rawDartDefines
        .split(",")
        .filter { it.isNotBlank() }
        .mapNotNull { encoded ->
            runCatching {
                String(Base64.getDecoder().decode(encoded), Charsets.UTF_8)
            }.getOrNull()
        }
    val rewardedId = decodedDefines
        .firstOrNull { it.startsWith("ADMOB_REWARDED_ANDROID=") }
        ?.substringAfter("ADMOB_REWARDED_ANDROID=")
        ?.trim()
        .orEmpty()
    if (rewardedId.isEmpty()) {
        throw GradleException(
            "Release build requires --dart-define=ADMOB_REWARDED_ANDROID=ca-app-pub-XXXX/ZZZZ.\n" +
                "Example:\n" +
                "  flutter build appbundle --release -PADMOB_APP_ID=ca-app-pub-XXXX~YYYY " +
                "--dart-define=ADMOB_REWARDED_ANDROID=ca-app-pub-XXXX/ZZZZ"
        )
    }
}

flutter {
    source = "../.."
}
