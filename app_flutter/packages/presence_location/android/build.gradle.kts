group = "com.thanhbk.presence_location"
version = "1.0-SNAPSHOT"

plugins {
    id("com.android.library")
}

// The app sets android.builtInKotlin=false (gradle.properties): the Kotlin plugin is applied here.
if (providers.gradleProperty("android.builtInKotlin").orNull?.toBoolean() == false) {
    apply(plugin = "org.jetbrains.kotlin.android")
}

android {
    namespace = "com.thanhbk.presence_location"
    compileSdk = maxOf(flutter.compileSdkVersion, 37)

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        minSdk = flutter.minSdkVersion
    }
}

project.extensions.configure(org.jetbrains.kotlin.gradle.dsl.KotlinAndroidProjectExtension::class.java) {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

dependencies {
    // The same version as geolocator_android.
    implementation("com.google.android.gms:play-services-location:21.2.0")
    implementation("androidx.core:core:1.18.0")
}
