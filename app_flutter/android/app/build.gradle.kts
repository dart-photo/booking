plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
    id("com.google.gms.google-services")
}

// Build settings come from DARTNOW_* environment variables only (macOS: ~/.zshenv), never from a file:
// every worktree, clone and CI job then sees the same values. docs/RELEASE-SIGNING.md, docs/SETUP.md
fun secret(name: String): String = System.getenv(name)?.takeIf { it.isNotBlank() } ?: ""

// be#16: release builds are signed only with the private upload key, named by DARTNOW_ANDROID_UPLOAD_*.
// The committed debug.keystore is public and never signs a release; without the upload key a release build fails. docs/RELEASE-SIGNING.md
data class ReleaseKey(val storeFile: String, val storePassword: String, val keyAlias: String, val keyPassword: String)

val releaseKey: ReleaseKey? = run {
    val storeFile = secret("DARTNOW_ANDROID_UPLOAD_STORE_FILE")
    val storePassword = secret("DARTNOW_ANDROID_UPLOAD_STORE_PASSWORD")
    val keyAlias = secret("DARTNOW_ANDROID_UPLOAD_KEY_ALIAS")
    val keyPassword = secret("DARTNOW_ANDROID_UPLOAD_KEY_PASSWORD")
    if (listOf(storeFile, storePassword, keyAlias, keyPassword).all { it.isNotEmpty() }) {
        ReleaseKey(storeFile, storePassword, keyAlias, keyPassword)
    } else null
}

android {
    namespace = "com.thanhbk.photobooking"
    // permission_handler_android 14.x needs 37; flutter.compileSdkVersion is still 36.
    compileSdk = maxOf(flutter.compileSdkVersion, 37)
    ndkVersion = flutter.ndkVersion

    buildFeatures {
        resValues = true
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.thanhbk.photobooking"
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
        resValue("string", "facebook_client_token", secret("DARTNOW_FACEBOOK_CLIENT_TOKEN"))
        // #431: AdMob app id (not a secret); Google's public test app id when DARTNOW_ADMOB_ANDROID_APP_ID is unset.
        resValue("string", "admob_app_id", secret("DARTNOW_ADMOB_ANDROID_APP_ID").ifBlank { "ca-app-pub-3940256099942544~3347511713" })
    }

    // One debug key for the whole team (app/debug.keystore, committed; debug builds only; this key is public),
    // so a debug APK built on any machine, from VS Code or a terminal, installs over another one on the same device.
    signingConfigs {
        getByName("debug") {
            storeFile = file("debug.keystore")
            storePassword = "android"
            keyAlias = "androiddebugkey"
            keyPassword = "android"
        }
        if (releaseKey != null) {
            create("release") {
                // Relative paths are resolved from android/ (absolute paths are kept).
                storeFile = rootProject.file(releaseKey.storeFile)
                storePassword = releaseKey.storePassword
                keyAlias = releaseKey.keyAlias
                keyPassword = releaseKey.keyPassword
            }
        }
    }

    buildTypes {
        release {
            signingConfig = if (releaseKey != null) signingConfigs.getByName("release") else null
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro"
            )
        }
        findByName("profile")?.apply {
            signingConfig = signingConfigs.getByName("debug")
        }
    }
}

// be#16: no silent unsigned or debug-signed release artifact.
if (releaseKey == null) {
    tasks.configureEach {
        if (name == "packageRelease" || name == "signReleaseBundle") {
            doFirst {
                throw GradleException(
                    "Release signing key missing. Set DARTNOW_ANDROID_UPLOAD_STORE_FILE, " +
                        "DARTNOW_ANDROID_UPLOAD_STORE_PASSWORD, DARTNOW_ANDROID_UPLOAD_KEY_ALIAS and " +
                        "DARTNOW_ANDROID_UPLOAD_KEY_PASSWORD in the environment. " +
                        "See docs/RELEASE-SIGNING.md. The debug keystore never signs a release."
                )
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
