import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
val hasReleaseKeystore = keystorePropertiesFile.isFile
if (hasReleaseKeystore) {
    FileInputStream(keystorePropertiesFile).use { keystoreProperties.load(it) }
}

android {
    namespace = "com.bir.airlit"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.bir.airlit"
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
        // AdMob app ID for the AndroidManifest meta-data. Provide the real ID
        // with -PadmobAppId=ca-app-pub-... or ADMOB_APP_ID; otherwise the
        // sample test app ID is used.
        manifestPlaceholders["admobAppId"] =
            (project.findProperty("admobAppId") as String?)
                ?: System.getenv("ADMOB_APP_ID")
                ?: "ca-app-pub-3940256099942544~3347511713"
    }

    signingConfigs {
        if (hasReleaseKeystore) {
            create("release") {
                keyAlias = keystoreProperties.getProperty("keyAlias")
                keyPassword = keystoreProperties.getProperty("keyPassword")
                storeFile = keystoreProperties.getProperty("storeFile")?.let { file(it) }
                storePassword = keystoreProperties.getProperty("storePassword")
            }
        }
    }

    buildTypes {
        release {
            // Uses android/key.properties when present; falls back to debug
            // keys so local `flutter run --release` builds still work.
            signingConfig = if (hasReleaseKeystore) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }
            isMinifyEnabled = true
            // AGP 9 / R8 9.3 resource shrinking fails on --split-per-abi with
            // missing linked-resources-proto-format-*.ap_.
            isShrinkResources = false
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

flutter {
    source = "../.."
}

// Flutter 3.50 omits `dev_dependency` plugins (such as integration_test) from
// release builds, but debug tooling regenerates the shared
// GeneratedPluginRegistrant.java with those plugins included. When a debug
// session is active during a release build, javac can otherwise see a stale
// registrant that references a plugin deliberately left off the release
// classpath. Strip dev-only registrations immediately before release javac.
val releasePluginRegistrant = layout.projectDirectory
    .file("src/main/java/io/flutter/plugins/GeneratedPluginRegistrant.java")
    .asFile
val flutterPluginsMetadata = rootProject.projectDir.parentFile
    .resolve(".flutter-plugins-dependencies")

val releaseAdmobAppId =
    (project.findProperty("admobAppId") as String?)
        ?: System.getenv("ADMOB_APP_ID")
        ?: "ca-app-pub-3940256099942544~3347511713"
val usesTestAdmobAppId = releaseAdmobAppId == "ca-app-pub-3940256099942544~3347511713"
val strictRelease = (project.findProperty("strictRelease") as String?)?.toBoolean() == true

tasks.matching { it.name == "bundleRelease" || it.name == "assembleRelease" }.configureEach {
    doFirst {
        val warnings = mutableListOf<String>()
        if (!hasReleaseKeystore) {
            warnings += "android/key.properties is missing — bundle is signed with DEBUG keys and Play Console will reject it."
        }
        if (usesTestAdmobAppId) {
            warnings += "admobAppId is using Google's sample TEST app ID. Pass -PadmobAppId=ca-app-pub-... for production."
        }
        if (warnings.isNotEmpty()) {
            val message = buildString {
                appendLine("=== Play Store Release Check ===")
                warnings.forEach { appendLine("  - $it") }
                append("================================")
            }
            if (strictRelease) {
                throw GradleException(message)
            } else {
                logger.warn(message)
            }
        }
    }
}

tasks.matching { it.name == "compileReleaseJavaWithJavac" }.configureEach {
    doFirst {
        if (!releasePluginRegistrant.isFile || !flutterPluginsMetadata.isFile) {
            return@doFirst
        }
        val metadata = groovy.json.JsonSlurper()
            .parseText(flutterPluginsMetadata.readText()) as? Map<*, *>
            ?: return@doFirst
        val androidPlugins =
            (metadata["plugins"] as? Map<*, *>)?.get("android") as? List<*>
                ?: return@doFirst
        val devPlugins = androidPlugins
            .filterIsInstance<Map<*, *>>()
            .filter { it["dev_dependency"] == true }
            .mapNotNull { it["name"] as? String }
            .toSet()
        if (devPlugins.isEmpty()) return@doFirst

        val original = releasePluginRegistrant.readText()
        val lines = original.split("\n")
        val cleaned = mutableListOf<String>()
        var index = 0
        while (index < lines.size) {
            val line = lines[index]
            if (line.trim() == "try {" &&
                index + 1 < lines.size &&
                lines[index + 1].contains("flutterEngine.getPlugins().add(")
            ) {
                var end = index
                while (end < lines.size && lines[end].trim() != "}") end++
                if (end < lines.size) {
                    val block = lines.subList(index, end + 1)
                    val isDevPlugin = devPlugins.any { plugin ->
                        block.any { it.contains("\"Error registering plugin $plugin,") }
                    }
                    if (isDevPlugin) {
                        index = end + 1
                        continue
                    }
                }
            }
            cleaned += line
            index++
        }
        val sanitized = cleaned.joinToString("\n")
        if (sanitized != original) {
            releasePluginRegistrant.writeText(sanitized)
        }
    }
}
