# Android release checklist

The application ID is `com.enkeyeou.little_by_little`. Don't change it after
publishing.

Release builds currently use the debug key. Complete these steps before
publishing.

## 1. Create an upload key

Run this once, and save the file outside the repository:

```bash
keytool -genkey -v -keystore <path>/upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

Back up the keystore and its passwords somewhere safe. Never commit them.

## 2. Add `android/key.properties`

This file is already ignored by git.

```properties
storePassword=<store password>
keyPassword=<key password>
keyAlias=upload
storeFile=<absolute path to upload-keystore.jks>
```

## 3. Sign release builds with it

In `android/app/build.gradle.kts`, add above `plugins`:

```kotlin
import java.io.FileInputStream
import java.util.Properties
```

Add above `android {`:

```kotlin
val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}
```

Inside `android`, before `buildTypes`:

```kotlin
    signingConfigs {
        create("release") {
            keyAlias = keystoreProperties["keyAlias"] as String?
            keyPassword = keystoreProperties["keyPassword"] as String?
            storeFile = keystoreProperties["storeFile"]?.let { file(it) }
            storePassword = keystoreProperties["storePassword"] as String?
        }
    }
```

In `buildTypes.release`, replace the debug signing line:

```kotlin
            signingConfig = signingConfigs.getByName("release")
```

## 4. Build and check

```bash
flutter build appbundle
```

Raise `version` in `pubspec.yaml` for every release. See Flutter's
[Android deployment guide](https://docs.flutter.dev/deployment/android) for
publishing to Google Play.
