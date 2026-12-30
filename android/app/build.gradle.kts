import java.io.File

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// The release key comes from the environment, never from the repository. CI
// writes it from a secret; a local build can point the same variables at a copy
// the owner keeps. Without them the release build falls back to the debug key,
// which is only good enough for a local test.
val releaseKeystorePath: String? = System.getenv("HABITLY_KEYSTORE_PATH")
val releaseKeystoreAlias: String? = System.getenv("HABITLY_KEYSTORE_ALIAS")
val releaseStorePassword: String? = System.getenv("HABITLY_KEYSTORE_STORE_PASSWORD")
val releaseKeyPassword: String? = System.getenv("HABITLY_KEYSTORE_KEY_PASSWORD")
val hasReleaseKey = releaseKeystorePath?.let { File(it).isFile } == true &&
    releaseKeystoreAlias != null &&
    releaseStorePassword != null &&
    releaseKeyPassword != null

android {
    namespace = "dev.eslam.habit_tracker"
    compileSdk = 37
    ndkVersion = flutter.ndkVersion

    compileOptions {
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "dev.eslam.habit_tracker"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        multiDexEnabled = true
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (hasReleaseKey) {
            create("release") {
                storeFile = File(releaseKeystorePath!!)
                storePassword = releaseStorePassword
                keyAlias = releaseKeystoreAlias
                keyPassword = releaseKeyPassword
            }
        }
    }

    buildTypes {
        release {
            // The app's own key when it is available, so an update keeps the
            // same identity; the debug key only when building without it.
            signingConfig = if (hasReleaseKey) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}

flutter {
    source = "../.."
}
