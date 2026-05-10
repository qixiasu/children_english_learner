plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.example.children_english_learner"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    buildFeatures {
        buildConfig = true
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.example.children_english_learner"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName

        // 腾讯云 SOE 评测密钥（请替换为你的实际密钥，或通过 --dart-define 传入）
        // 在 Flutter 端使用: --dart-define=TENCENT_APP_ID=xxx
        this.buildConfigField("int", "TENCENT_APP_ID", "0")
        this.buildConfigField("String", "TENCENT_SECRET_ID", "\"\"")
        this.buildConfigField("String", "TENCENT_SECRET_KEY", "\"\"")
        this.buildConfigField("String", "TENCENT_TOKEN", "\"\"")
    }

    buildTypes {
        release {
            // TODO: Add your own signing config for the release build.
            // Signing with the debug keys for now, so `flutter run --release` works.
            signingConfig = signingConfigs.getByName("debug")
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")
        }
    }
}

flutter {
    source = "../.."
}

dependencies {
    // 腾讯云 SOE 语音评测 SDK
    implementation(fileTree("libs") { include("*.aar") })
    // OkHttp (腾讯 SDK 内部依赖)
    implementation("com.squareup.okhttp3:okhttp:4.2.2")
}
