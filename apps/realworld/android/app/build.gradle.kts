plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
}

android {
    namespace = "com.pronto.realworld"
    compileSdk = 36

    defaultConfig {
        applicationId = "com.pronto.realworld"
        minSdk = 30
        targetSdk = 35
        versionCode = 1
        versionName = "1.0"
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_21
        targetCompatibility = JavaVersion.VERSION_21
    }

    sourceSets {
        getByName("main") {
            assets.srcDirs("../bundle")
        }
    }
}

kotlin {
    jvmToolchain(21)
}

dependencies {
    implementation("com.pronto:divkit-android:0.1.0")
    implementation("io.github.dokar3:quickjs-kt-android:1.0.14")
    implementation("androidx.appcompat:appcompat:1.7.0")
}
