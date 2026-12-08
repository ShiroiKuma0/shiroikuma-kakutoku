import java.io.FileInputStream
import java.util.Properties
import com.android.build.api.variant.FilterConfiguration.FilterType.*
import com.android.build.gradle.internal.api.ApkVariantOutputImpl
import org.jetbrains.kotlin.gradle.dsl.JvmTarget

plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
    // The Flutter Gradle Plugin must be applied after the Android Gradle plugin.
    id("dev.flutter.flutter-gradle-plugin")
}

val localProperties = Properties()
val localPropertiesFile = rootProject.file("local.properties")
if (localPropertiesFile.exists()) {
    localPropertiesFile.reader(Charsets.UTF_8).use { reader ->
        localProperties.load(reader)
    }
}

var flutterVersionCode = localProperties.getProperty("flutter.versionCode") ?: "1"
var flutterVersionName = localProperties.getProperty("flutter.versionName") ?: "1.0"

val keystoreProperties = Properties()
// shiroikuma-kakutoku fork: the signing file is the gitignored keystore.properties at the
// repository root (the rule of every 白い熊 fork); upstream's android/key.properties is the fallback.
val keystorePropertiesFile = rootProject.file("../keystore.properties").takeIf { it.exists() }
    ?: rootProject.file("key.properties")
val keystorePropertiesExists = keystorePropertiesFile.exists()
if (keystorePropertiesExists) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}

kotlin {
    compilerOptions {
        jvmTarget.set(JvmTarget.JVM_17)
    }
}

// shiroikuma-kakutoku fork: identity + versioning from ../fork.properties (repo root).
// VERSION_NAME tracks upstream Obtainium's version name; BUILD_NUMBER is our +N counter on it.
// forkVersionName = "<VERSION_NAME>+<BUILD_NUMBER, 3 digits>"; the counter is zero-padded so
// version strings and APK filenames sort in build order (+010 after +009, not before +9) — the
// global after-build rule. forkVersionCode = FORK_VERSION_CODE, a plain number that
// build-fork.sh raises by one with every build — never computed from upstream's code.
val forkProperties = Properties()
val forkPropertiesFile = rootProject.file("../fork.properties")
if (forkPropertiesFile.exists()) {
    forkPropertiesFile.reader(Charsets.UTF_8).use { forkProperties.load(it) }
}
val forkAppId = forkProperties.getProperty("APP_ID") ?: "shiroikuma.kakutoku"
val forkBuildNumber = (forkProperties.getProperty("BUILD_NUMBER") ?: "1").toInt()
val forkVersionName =
    "${forkProperties.getProperty("VERSION_NAME") ?: flutterVersionName}+${"%03d".format(forkBuildNumber)}"
val forkVersionCode =
    (forkProperties.getProperty("FORK_VERSION_CODE")
        ?: error("fork.properties: FORK_VERSION_CODE is missing")).trim().toInt()

android {
    namespace = "dev.imranr.obtainium"
    // Versioned form so the SDK's minor-version directory (android-37.0) is
    // found by tooling that installs platforms as `android-<major>.<minor>`
    // (F-Droid's build server, GitHub runners). Requires AGP 9.1+.
    compileSdk {
        version = release(37) {
            minorApiLevel = 0
        }
    }
    ndkVersion = "28.2.13676358"

    compileOptions {
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = forkAppId
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = 26
        targetSdk = flutter.targetSdkVersion
        versionCode = forkVersionCode
        versionName = forkVersionName
    }

    flavorDimensions += "default"

    productFlavors {
        create("normal") {
            dimension = "default"
            applicationIdSuffix = ""
        }
        create("fdroid") {
            dimension = "default"
            applicationIdSuffix = ".fdroid"
        }
    }

    signingConfigs {
        create("release") {
            keyAlias = keystoreProperties["keyAlias"] as String?
            keyPassword = keystoreProperties["keyPassword"] as String?
            storeFile = keystoreProperties["storeFile"]?.let { file(it) }
            storePassword = keystoreProperties["storePassword"] as String?
        }
    }

    buildTypes {
        getByName("release") {
            val releaseSigningConfig = signingConfigs.getByName("release")
            signingConfig = if (keystorePropertiesExists && releaseSigningConfig.storeFile != null) {
                releaseSigningConfig
            } else {
                if (gradle.startParameter.taskNames.any { it.contains("release", ignoreCase = true) }) {
                    logger.error(
                        """
                            WARNING: You are trying to create a release build, but a key.properties file was not found.
                                     You will need to sign the APKs separately.

                            To sign a release build automatically, a keystore properties file is required.

                            The following is an example configuration.
                            Create a file named [project]/android/key.properties that contains a reference to your keystore.
                            Don't include the angle brackets (< >). They indicate that the text serves as a placeholder for your values.

                            storePassword=<keystore password>
                            keyPassword=<key password>
                            keyAlias=<key alias>
                            storeFile=<keystore file location>

                            For more info, see:
                            * https://docs.flutter.dev/deployment/android#sign-the-app
                        """.trimIndent()
                    )
                }
                null
            }
        }
        getByName("debug") {
            applicationIdSuffix = ".debug"
            versionNameSuffix = "-debug"
        }
    }
}

val abiCodes = mapOf("x86_64" to 1, "armeabi-v7a" to 2, "arm64-v8a" to 3)

android.applicationVariants.configureEach {
    val variant = this
    variant.outputs.forEach { output ->
        val abiVersionCode = abiCodes[output.filters.find { it.filterType == "ABI" }?.identifier]
        if (abiVersionCode != null) {
            (output as ApkVariantOutputImpl).versionCodeOverride = variant.versionCode * 10 + abiVersionCode
        }
    }
}


dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.5")
}

flutter {
    source = "../.."
}
