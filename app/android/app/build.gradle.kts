import java.io.File
import java.util.Properties

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// The Play upload key lives outside the repository, on the owner's machine only.
val home: String = System.getProperty("user.home")
// COMMANDVIBE_KEY_PROPERTIES points elsewhere, e.g. for a check with a throwaway key.
val keyPropertiesFile = System.getenv("COMMANDVIBE_KEY_PROPERTIES")?.let(::File)
    ?: File(home, "keystores/commandvibe/key.properties")
val keyProperties = Properties().apply {
    if (keyPropertiesFile.exists()) {
        keyPropertiesFile.inputStream().use { load(it) }
    }
}

fun keystorePath(value: String): File =
    if (value.startsWith("~/")) File(home, value.removePrefix("~/")) else keyPropertiesFile.resolveSibling(value)

// A release signed with the shared debug key would look fine and be refused by Play; stop it here instead.
gradle.taskGraph.whenReady {
    val releaseRequested = allTasks.any { it.name.contains("Release") }
    if (releaseRequested && !keyPropertiesFile.exists()) {
        throw GradleException(
            "Release signing: ${keyPropertiesFile.path} not found. It needs storeFile, storePassword, " +
                "keyAlias and keyPassword of the Play upload key (see docs/deploy.md). Debug builds need none.",
        )
    }
}

android {
    namespace = "com.karavanstudio.commandvibe"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        // Required by flutter_local_notifications, which the push library depends on.
        isCoreLibraryDesugaringEnabled = true
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.karavanstudio.commandvibe"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        create("upload") {
            if (keyPropertiesFile.exists()) {
                storeFile = keystorePath(keyProperties.getProperty("storeFile"))
                storePassword = keyProperties.getProperty("storePassword")
                keyAlias = keyProperties.getProperty("keyAlias")
                keyPassword = keyProperties.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("upload")
        }
    }
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}

flutter {
    source = "../.."
}
