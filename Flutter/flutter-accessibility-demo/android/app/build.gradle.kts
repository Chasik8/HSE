plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "ru.hse.nis.a11y_demo"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "ru.hse.nis.a11y_demo"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    // Две версии одного экрана — два приложения рядом на телефоне:
    //   flutter build apk --flavor before --dart-define=V=before
    //   flutter build apk --flavor after  --dart-define=V=after
    flavorDimensions += "version"
    productFlavors {
        create("before") {
            dimension = "version"
            applicationIdSuffix = ".before"
            manifestPlaceholders["appName"] = "Кофейня: до правки"
        }
        create("after") {
            dimension = "version"
            applicationIdSuffix = ".after"
            manifestPlaceholders["appName"] = "Кофейня: после правки"
        }
    }

    buildTypes {
        release {
            // Учебный проект: подпись debug-ключом, APK ставится вручную.
            signingConfig = signingConfigs.getByName("debug")
        }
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
