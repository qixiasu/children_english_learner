# flutter-build

Flutter build troubleshooting and fix skill. Use when `flutter build` fails, `dart analyze` reports errors, or Gradle/Android SDK issues occur.

## Diagnostic Workflow

### Step 1: Identify Build Type
```
flutter build apk     → Android APK
flutter build ios     → iOS (macOS only)
flutter build windows → Windows desktop
flutter build linux   → Linux desktop
```

### Step 2: Run Fresh Analysis
```bash
flutter pub get
dart analyze
```
If analysis fails → fix Dart errors first (type errors, missing imports).

### Step 3: Check Platform-Specific Issues

#### Android APK Build Failures
```bash
# Clean and refresh
flutter clean
flutter pub get

# Check Android SDK
flutter doctor -v | grep -A5 "Android"

# Common issues:
# 1. Gradle version mismatch
#    → Edit android/build.gradle → classpath 'com.android.tools.build:gradle:VERSION'
# 2. NDK not found
#    → flutter config --android-ndk-path /path/to/ndk
# 3. Kotlin version conflict
#    → Edit android/settings.gradle → id "org.jetbrains.kotlin.android" version "1.9.x"
```

#### iOS Build Failures (macOS only)
```bash
# Check iOS licenses
flutter doctor --ios-licenses

# Update iOS pods
cd ios && pod repo update && pod install

# Common issues:
# 1. CocoaPods not installed → sudo gem install cocoapods
# 2. Xcode command line tools → xcode-select --install
# 3. Podfile iOS version too low → minimum 12.0
```

#### Windows/Linux Desktop Failures
```bash
# Enable desktop support
flutter config --enable-windows-desktop
flutter config --enable-linux-desktop

# Linux specific
sudo apt install clang cmake ninja-build pkg-config libgtk-3-dev
```

### Step 4: Common Error Fixes

| Error Pattern | Fix |
|--------------|-----|
| `Gradle build failed...compileSdkVersion` | Update `android/app/build.gradle` → `compileSdkVersion 34` |
| `NDK not found` | Set `ANDROID_NDK_HOME` env or `flutter config --android-ndk-path` |
| `Kotlin null safety` | Add `kotlinOptions { freeCompilerArgs += ['-opt-in=kotlin.RequiresOptIn'] }` |
| `audio_session` pod fails | `cd android && ./gradlew clean` |
| `sqflite` FFI error on desktop | Ensure `sqflite_common_ffi` initialized in `main()` before database calls |
| `flutter_tts` initialization fails | Check Android manifest permissions for `INTERNET` |
| `record` permission denied | Add to `AndroidManifest.xml`: `<uses-permission android:name="android.permission.RECORD_AUDIO"/>` |
| Build slow | Use `--debug` first, then `--obfuscate --split-debug-info` for release |

### Step 5: Incremental Build Test
After fixing, test with minimal build:
```bash
flutter build apk --debug
```

## Flutter Doctor Check

Always run `flutter doctor -v` and address ALL items marked ❌:
```
✗ Android toolchain - develop for Android devices
✗ Xcode - develop for iOS and macOS (macOS only)
✗ Chrome - web development (if web target)
```

## Prevention

- Commit `android/gradle.properties` with `android.useAndroidX=true` and `android.enableJetifier=true`
- Pin Flutter version in `flutter_channel` for CI reproducibility
- Run `flutter pub upgrade --major-versions` only on feature branches, not main

## Invocation

This skill is invoked automatically when build errors occur. You can also trigger manually:
```
/flutter-build
```
