import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    // Nombre interno, distinto a propósito de los identificadores de abajo:
    // antes de la primera compilación, Flutter lo toma por el de la app y es la
    // que desinstala al acabar los tests de integración.
    namespace = "com.uranodev.alba.app"
    // permission_handler_android exige compilar con el SDK 37. No cambia en qué
    // Android funciona la app (eso lo fija minSdk).
    compileSdk = 37
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        // Android 7 o posterior; el Mate 20 Lite tiene Android 10.
        minSdk = 24
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    // Cada ambiente es una app distinta para Android, con sus propios datos:
    // instalar o borrar una no toca la otra.
    flavorDimensions += "ambiente"
    productFlavors {
        create("produccion") {
            dimension = "ambiente"
            // No se cambia: Android lo trata como otra app (se pierden alarmas,
            // ajustes y la elección como pantalla de inicio).
            applicationId = "com.uranodev.alba"
            manifestPlaceholders["appLabel"] = "Alba"
        }
        create("pruebas") {
            dimension = "ambiente"
            applicationId = "com.uranodev.alba.pruebas"
            manifestPlaceholders["appLabel"] = "Alba (pruebas)"
        }
    }

    // La firma de release sale de android/key.properties (no se versiona,
    // igual que la llave). Sin ese archivo, la release se firma con la llave
    // de depuración para que `flutter run --release` siga funcionando.
    val keyProperties = Properties()
    val keyPropertiesFile = rootProject.file("key.properties")
    if (keyPropertiesFile.exists()) {
        keyPropertiesFile.inputStream().use { keyProperties.load(it) }
    }

    signingConfigs {
        if (keyPropertiesFile.exists()) {
            create("release") {
                keyAlias = keyProperties.getProperty("keyAlias")
                keyPassword = keyProperties.getProperty("keyPassword")
                storeFile = file(keyProperties.getProperty("storeFile"))
                storePassword = keyProperties.getProperty("storePassword")
            }
        }
    }

    buildTypes {
        release {
            signingConfig = if (keyPropertiesFile.exists()) {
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

flutter {
    source = "../.."
}
