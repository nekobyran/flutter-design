import java.security.KeyStore
import java.security.cert.CertificateFactory
import java.util.Properties

plugins {
    id("com.android.application")
    id("dev.flutter.flutter-gradle-plugin")
}

val releaseSigningDir = file("signing")
val releaseKeystoreFile = releaseSigningDir.resolve("release.keystore")
val releasePropertiesFile = releaseSigningDir.resolve("release.properties")
val releaseCertificateFile = releaseSigningDir.resolve("release.cer")
val releaseRequested = gradle.startParameter.taskNames.any {
    it.contains("release", ignoreCase = true)
}
val releaseSigningReady =
    releaseKeystoreFile.isFile && releasePropertiesFile.isFile && releaseCertificateFile.isFile
val releaseSigningProperties = Properties()

if (releaseRequested && !releaseSigningReady) {
    throw GradleException(
        "Android Release signing material is missing. Expected " +
            "android/app/signing/release.keystore, release.properties, and release.cer. " +
            "Release builds never fall back to the debug key.",
    )
}

if (releaseSigningReady) {
    releasePropertiesFile.inputStream().use(releaseSigningProperties::load)
}

fun requiredReleaseSigningProperty(name: String): String =
    releaseSigningProperties.getProperty(name)?.takeIf { it.isNotBlank() }
        ?: throw GradleException("Missing Android Release signing property: $name")

fun verifyReleaseCertificateContinuity() {
    val keyStore = KeyStore.getInstance("PKCS12")
    releaseKeystoreFile.inputStream().use {
        keyStore.load(it, requiredReleaseSigningProperty("storePassword").toCharArray())
    }
    val alias = requiredReleaseSigningProperty("keyAlias")
    val actualCertificate = keyStore.getCertificate(alias)
        ?: throw GradleException("Android Release signing certificate is missing for alias: $alias")
    val expectedCertificate = releaseCertificateFile.inputStream().use {
        CertificateFactory.getInstance("X.509").generateCertificate(it)
    }
    if (!actualCertificate.encoded.contentEquals(expectedCertificate.encoded)) {
        throw GradleException(
            "Android Release signing certificate changed. Restore the original project Release key.",
        )
    }
}

if (releaseSigningReady) {
    verifyReleaseCertificateContinuity()
}

android {
    namespace = "com.example.initialized_blank_flutter"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.example.initialized_blank_flutter"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        create("release") {
            if (releaseSigningReady) {
                storeFile = releaseKeystoreFile
                storePassword = requiredReleaseSigningProperty("storePassword")
                keyAlias = requiredReleaseSigningProperty("keyAlias")
                keyPassword = requiredReleaseSigningProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("release")
            isMinifyEnabled = true
            isShrinkResources = true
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
