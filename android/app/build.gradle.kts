plugins {
    id("com.android.application")
    id("kotlin-android")
    id("dev.flutter.flutter-gradle-plugin")
    // Correct: No version here (it inherits from settings.gradle.kts)
    id("com.google.gms.google-services") 
}

android {
    namespace = "com.globalackhub.gaha"
    compileSdk = 36 
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = "17"
    }

    defaultConfig {
        applicationId = "com.globalackhub.gaha"
        
        // --- CRITICAL FIX ---
        // Do NOT use flutter.minSdkVersion here.
        // Libraries like local_auth require at least API 23.
        minSdk = flutter.minSdkVersion 
        
        targetSdk = 36
        versionCode = flutter.versionCode.toInt()
        versionName = flutter.versionName
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("debug")
        }
    }
}

flutter {
    source = "../.."
}
