plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "dev.uqoder.uqoder"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "dev.uqoder.uqoder"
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

    buildTypes {
        release {
            // TODO: Add your own signing config for the release build.
            // Signing with the debug keys for now, so `flutter run --release` works.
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

// --- Rust FFI: compilar libuqoder_ffi.so antes de cada build ---
val buildRustFFI by tasks.registering(Exec::class) {
    group = "build"
    description = "Compila libuqoder_ffi.so para los ABIs de Android"
    workingDir = rootDir.parentFile.parentFile  // raíz del monorepo
    commandLine("bash", "tool/build-android-ffi.sh")
    // Solo re-ejecutar si cambian los fuentes Rust o el script
    inputs.dir(rootDir.parentFile.parentFile.resolve("crates"))
    inputs.file(rootDir.parentFile.parentFile.resolve("tool/build-android-ffi.sh"))
    outputs.dir(rootDir.parentFile.parentFile.resolve("app/android/app/src/main/jniLibs"))
}

tasks.named("preBuild") {
    dependsOn(buildRustFFI)
}

android {
    sourceSets {
        getByName("main") {
            jniLibs.srcDir("src/main/jniLibs")
        }
    }
}
