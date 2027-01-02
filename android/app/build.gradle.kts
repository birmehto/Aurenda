import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    id("dev.flutter.flutter-gradle-plugin")
}

fun loadProperties(file: java.io.File): Properties = Properties().apply {
    if (file.isFile) FileInputStream(file).use { load(it) }
}

fun readDotEnv(file: java.io.File, key: String): String? {
    if (!file.isFile) return null
    return file.useLines { lines ->
        lines.map { it.trim() }
            .firstOrNull { it.startsWith("$key=") }
            ?.substringAfter("=")
            ?.trim()
            ?.removeSurrounding("\"")
            ?.removeSurrounding("'")
            ?.takeIf { it.isNotEmpty() }
    }
}

val keystoreProps = loadProperties(rootProject.file("key.properties"))
val releaseStoreFile = keystoreProps.getProperty("storeFile")
    ?.takeIf { it.isNotBlank() }
    ?.let { rootProject.file(it) }
val hasReleaseKeystore =
    rootProject.file("key.properties").isFile && releaseStoreFile?.isFile == true
val admobAppId =
    (project.findProperty("admobAppId") as String?)?.takeIf { it.isNotBlank() }
        ?: System.getenv("ADMOB_APP_ID")?.takeIf { it.isNotBlank() }
        ?: readDotEnv(rootProject.projectDir.parentFile.resolve(".env"), "ADMOB_APP_ID")
        ?: ""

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
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        manifestPlaceholders["admobAppId"] = admobAppId
    }

    signingConfigs {
        if (hasReleaseKeystore) {
            create("release") {
                keyAlias = keystoreProps.getProperty("keyAlias")
                keyPassword = keystoreProps.getProperty("keyPassword")
                storeFile = releaseStoreFile
                storePassword = keystoreProps.getProperty("storePassword")
            }
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.findByName("release") ?: signingConfigs.getByName("debug")
            isMinifyEnabled = true
            // AGP 9 / R8 9.3 fails resource shrinking with --split-per-abi.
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

// Fail fast in strict mode (-PstrictRelease=true) or warn on debug signing / test AdMob ID.
tasks.matching { it.name == "bundleRelease" || it.name == "assembleRelease" }.configureEach {
    doFirst {
        val issues = buildList {
            if (!hasReleaseKeystore) add("android/key.properties missing (debug-signed).")
            if (admobAppId.isBlank()) add("ADMOB_APP_ID missing from .env / -PadmobAppId.")
        }
        if (issues.isEmpty()) return@doFirst
        val report = "Play Store release check:\n" + issues.joinToString("\n") { "  - $it" }
        if ((project.findProperty("strictRelease") as String?)?.toBoolean() == true) {
            throw GradleException(report)
        }
        logger.warn(report)
    }
}

// Strip dev-only plugins (e.g. integration_test) from the shared registrant before release javac.
tasks.matching { it.name == "compileReleaseJavaWithJavac" }.configureEach {
    doFirst {
        val registrant = layout.projectDirectory
            .file("src/main/java/io/flutter/plugins/GeneratedPluginRegistrant.java").asFile
        val metadataFile = rootProject.projectDir.parentFile.resolve(".flutter-plugins-dependencies")
        if (!registrant.isFile || !metadataFile.isFile) return@doFirst

        val metadata = groovy.json.JsonSlurper().parseText(metadataFile.readText()) as? Map<*, *>
        val devPlugins = ((metadata?.get("plugins") as? Map<*, *>)?.get("android") as? List<*>)
            ?.filterIsInstance<Map<*, *>>()
            ?.filter { it["dev_dependency"] == true }
            ?.mapNotNull { it["name"] as? String }
            ?.toSet()
            .orEmpty()
        if (devPlugins.isEmpty()) return@doFirst

        val original = registrant.readText()
        val devBlock = Regex(
            """(?m)^(\s*)try \{\n(?:\1.*\n)*?\1\} catch \(Exception e\) \{\n\1\s*Log\.e\(TAG, "Error registering plugin (?:${devPlugins.joinToString("|") { Regex.escape(it) }}),[\s\S]*?\n\1\}\n?""",
        )
        val sanitized = devBlock.replace(original, "")
        if (sanitized != original) registrant.writeText(sanitized)
    }
}
