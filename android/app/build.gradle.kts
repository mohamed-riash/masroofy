import java.util.Properties

plugins {
    id("com.android.application")
    // START: FlutterFire Configuration
    id("com.google.gms.google-services")
    id("com.google.firebase.crashlytics")
    // END: FlutterFire Configuration
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Release signing lives outside the repo (android/key.properties is git-ignored).
// Without it — e.g. on CI or a fresh clone — release builds fall back to the
// debug key so `flutter build` still works.
val keystoreProperties = Properties().apply {
    val file = rootProject.file("key.properties")
    if (file.exists()) file.inputStream().use { load(it) }
}
val hasReleaseKey = keystoreProperties.getProperty("storeFile")?.let { file(it).exists() } == true

android {
    namespace = "com.masroofy.app"
    // flutter_local_notifications & androidx.core 1.19 require compiling against API 37.
    compileSdk = maxOf(flutter.compileSdkVersion, 37)
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        // Required by flutter_local_notifications (java.time APIs on older Android).
        isCoreLibraryDesugaringEnabled = true
    }

    defaultConfig {
        // Must match the package registered in google-services.json.
        applicationId = "com.masroofy.app"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName

        // `flutter build apk --target-platform android-arm64` only adds the
        // Flutter engine for arm64, but plugins still ship their own .so for
        // every ABI. Android then installs the APK on a 32-bit phone and it
        // crashes at launch, so drop the other ABIs' libraries: such phones
        // refuse the APK up front instead. (The Flutter plugin resets
        // ndk.abiFilters itself, hence packaging excludes.)
        val targetPlatforms = project.findProperty("target-platform") as String?
        if (targetPlatforms != null) {
            val abiOf = mapOf(
                "android-arm" to "armeabi-v7a",
                "android-arm64" to "arm64-v8a",
                "android-x64" to "x86_64",
            )
            val wanted = targetPlatforms.split(",").mapNotNull { abiOf[it.trim()] }
            if (wanted.isNotEmpty()) {
                (abiOf.values + "x86" - wanted.toSet()).forEach {
                    packaging.jniLibs.excludes += "lib/$it/**"
                }
            }
        }
    }

    signingConfigs {
        if (hasReleaseKey) {
            create("release") {
                storeFile = file(keystoreProperties.getProperty("storeFile"))
                storePassword = keystoreProperties.getProperty("storePassword")
                keyAlias = keystoreProperties.getProperty("keyAlias")
                keyPassword = keystoreProperties.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName(if (hasReleaseKey) "release" else "debug")
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro",
            )
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.5")
    // local_auth needs an AppCompat theme on the FlutterFragmentActivity.
    implementation("androidx.appcompat:appcompat:1.7.1")
}

flutter {
    source = "../.."
}
