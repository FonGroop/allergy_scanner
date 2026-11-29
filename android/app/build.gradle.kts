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

val signingPropertiesFile = providers.environmentVariable("ANDROID_SIGNING_PROPERTIES")
    .map { rootProject.file(it) }
    .getOrElse(rootProject.file("key.properties"))
val releaseKeys = if (signingPropertiesFile.isFile) {
    Properties().apply { signingPropertiesFile.inputStream().use { load(it) } }
} else {
    null
}

android {
    namespace = "com.example.allergy_scanner"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.example.allergy_scanner"
        minSdk = 26
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    val releaseSigning = releaseKeys?.let { properties ->
        fun required(key: String): String = properties.getProperty(key)
            ?.takeIf { it.isNotBlank() }
            ?: error("Android signing properties must define $key.")

        signingConfigs.create("release") {
            storeFile = signingPropertiesFile.parentFile.resolve(required("storeFile"))
            storePassword = required("storePassword")
            keyAlias = required("keyAlias")
            keyPassword = required("keyPassword")
        }
    }

    buildTypes {
        release { signingConfig = releaseSigning }
        if (releaseSigning != null) {
            // Profile-mode device checks use the release App Check provider.
            getByName("profile") { signingConfig = releaseSigning }
        }
    }
}

if (releaseKeys == null) {
    val requireReleaseSigning = tasks.register("requireReleaseSigning") {
        doLast {
            error("Configure Android release signing in android/key.properties or ANDROID_SIGNING_PROPERTIES.")
        }
    }
    tasks.matching {
        it.name in setOf("assembleRelease", "bundleRelease", "packageRelease", "packageReleaseBundle")
    }.configureEach {
        dependsOn(requireReleaseSigning)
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

dependencies {
    implementation("com.google.mlkit:text-recognition:16.0.1")
}
