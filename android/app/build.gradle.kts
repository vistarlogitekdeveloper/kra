import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Release signing (see android/RELEASE_SIGNING.md). android/key.properties and
// the keystore it points at stay on the build machine — both are git-ignored
// (android/.gitignore). Without them the release build falls back to the debug
// key, so a fresh checkout still builds (a test build only; Play rejects it).
val keystorePropertiesFile = rootProject.file("key.properties")
val keystoreProperties = Properties().apply {
    if (keystorePropertiesFile.exists()) load(FileInputStream(keystorePropertiesFile))
}
val hasReleaseKey = keystorePropertiesFile.exists()
logger.lifecycle(
    if (hasReleaseKey) ">> Release build signed with the release key (android/key.properties)"
    else ">> No android/key.properties: release build signed with the DEBUG key (test builds only)"
)

android {
    namespace = "com.example.krafrontend"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    defaultConfig {
        // Permanent Play Store id (Play rejects com.example.*). NEVER change it
        // again: Android and Play treat a new id as a different app. Phones with
        // an old com.example.krafrontend APK get this as a second app and should
        // uninstall the old one. `namespace` above is only the Kotlin package of
        // MainActivity and can stay as it is.
        applicationId = "com.vistarlogitek.kra"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // From pubspec.yaml `version: <name>+<code>`. The code MUST go up for
        // every upload; Play refuses a number it has seen.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (hasReleaseKey) {
            create("release") {
                keyAlias = keystoreProperties.getProperty("keyAlias")
                keyPassword = keystoreProperties.getProperty("keyPassword")
                storeFile = file(keystoreProperties.getProperty("storeFile"))
                storePassword = keystoreProperties.getProperty("storePassword")
            }
        }
    }

    buildTypes {
        release {
            signingConfig = if (hasReleaseKey) {
                signingConfigs.getByName("release")
            } else {
                // No key on this machine: debug-signed. Fine for a test build;
                // never upload one to Play.
                signingConfigs.getByName("debug")
            }
        }
    }
}

flutter {
    source = "../.."
}
