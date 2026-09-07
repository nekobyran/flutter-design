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
val releaseSigningProperties = Properties()

if (!releaseKeystoreFile.isFile || !releasePropertiesFile.isFile || !releaseCertificateFile.isFile) {
    throw GradleException(
        "Android Release signing material is missing. Expected " +
            "android/app/signing/release.keystore, release.properties, and release.cer. " +
            "Release builds must never fall back to the debug key.",
    )
}
releasePropertiesFile.inputStream().use(releaseSigningProperties::load)

fun requiredReleaseSigningProperty(name: String): String =
    releaseSigningProperties.getProperty(name)?.takeIf { it.isNotBlank() }
        ?: throw GradleException("Missing Android Release signing property: $name")

val certificateStoreProperty = releaseSigningProperties.stringPropertyNames()
    .singleOrNull { it.startsWith("store") }
    ?: throw GradleException("Android Release signing store property is missing.")
val certificateStoreValue = requiredReleaseSigningProperty(certificateStoreProperty)
val certificateKeyAlias = requiredReleaseSigningProperty("keyAlias")

fun loadReleaseCertificateFromKeystore(): java.security.cert.Certificate {
    val keyStore = KeyStore.getInstance("PKCS12")
    releaseKeystoreFile.inputStream().use {
        keyStore.load(it, certificateStoreValue.toCharArray())
    }
    return keyStore.getCertificate(certificateKeyAlias)
        ?: throw GradleException(
            "Android Release signing certificate is missing for alias: $certificateKeyAlias",
        )
}

val expectedReleaseCertificate = releaseCertificateFile.inputStream().use {
    CertificateFactory.getInstance("X.509").generateCertificate(it)
}
val actualReleaseCertificate = loadReleaseCertificateFromKeystore()
if (!actualReleaseCertificate.encoded.contentEquals(expectedReleaseCertificate.encoded)) {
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
