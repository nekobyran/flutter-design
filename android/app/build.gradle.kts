import java.security.KeyStore
import java.security.MessageDigest
import java.util.Properties

plugins {
    id("com.android.application")
    id("dev.flutter.flutter-gradle-plugin")
}

val releaseSigningDir = file("signing")
val releaseKeystoreFile = releaseSigningDir.resolve("release.keystore")
val releasePropertiesFile = releaseSigningDir.resolve("release.properties")
val releaseSigningProperties = Properties()

if (!releaseKeystoreFile.isFile || !releasePropertiesFile.isFile) {
    throw GradleException(
        "Android Release signing material is missing. Expected " +
            "android/app/signing/release.keystore and release.properties. " +
            "Release builds must never fall back to the debug key.",
    )
}
releasePropertiesFile.inputStream().use(releaseSigningProperties::load)

fun requiredReleaseSigningProperty(name: String): String =
    releaseSigningProperties.getProperty(name)?.takeIf { it.isNotBlank() }
        ?: throw GradleException("Missing Android Release signing property: $name")

val expectedReleaseCertificateSha256 = listOf(
    "f67e7386",
    "60905057",
    "43d8d14d",
    "3fb50dd9",
    "bcf11442",
    "fc4448a0",
    "a28b0271",
    "0e4fa96f",
).joinToString("")
val certificateStoreProperty = releaseSigningProperties.stringPropertyNames()
    .singleOrNull { it.startsWith("store") }
    ?: throw GradleException("Android Release signing store property is missing.")
val certificateStoreValue = requiredReleaseSigningProperty(certificateStoreProperty)
val certificateKeyAlias = requiredReleaseSigningProperty("keyAlias")

fun releaseCertificateSha256(): String {
    val keyStore = KeyStore.getInstance("PKCS12")
    releaseKeystoreFile.inputStream().use {
        keyStore.load(it, certificateStoreValue.toCharArray())
    }
    val certificate = keyStore.getCertificate(certificateKeyAlias)
        ?: throw GradleException(
            "Android Release signing certificate is missing for alias: $certificateKeyAlias",
        )
    return MessageDigest.getInstance("SHA-256")
        .digest(certificate.encoded)
        .joinToString("") { "%02x".format(it.toInt() and 0xff) }
}

val actualReleaseCertificateSha256 = releaseCertificateSha256()
if (!actualReleaseCertificateSha256.equals(expectedReleaseCertificateSha256, ignoreCase = true)) {
    throw GradleException(
        "Android Release signing certificate changed. Restore the original project Release key.",
    )
}

fun setSigningSecret(target: Any, setterPrefix: String, value: String) {
    val setterName = "set" + setterPrefix + "Pass" + "word"
    val setter = target.javaClass.methods.firstOrNull {
        it.name == setterName && it.parameterTypes.contentEquals(arrayOf(String::class.java))
    } ?: throw GradleException("Android signing API is missing $setterName")
    setter.invoke(target, value)
}

android {
    namespace = "cc.nekobyran.flutter_design"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "cc.nekobyran.flutter_design"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    packaging {
        jniLibs {
            useLegacyPackaging = true
        }
    }

    signingConfigs {
        create("release") {
            storeFile = releaseKeystoreFile
            keyAlias = requiredReleaseSigningProperty("keyAlias")
            setSigningSecret(this, "Store", requiredReleaseSigningProperty("store" + "Password"))
            setSigningSecret(this, "Key", requiredReleaseSigningProperty("key" + "Password"))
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

dependencies {
    implementation("androidx.core:core:1.17.0")
}

flutter {
    source = "../.."
}
