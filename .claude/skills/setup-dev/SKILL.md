# setup-dev

Check and set up local development environment for the Flutter project.

## Environment Requirements

### Required
- Flutter SDK 3.16+ (`flutter --version`)
- Dart 3.3.0+
- Android SDK (for Android builds)
- USB debugging enabled on Android device OR Android emulator

### Optional
- Xcode 15+ (for iOS builds, macOS only)
- Windows SDK (for Windows desktop builds)
- Linux GTK libraries (for Linux desktop builds)

## Quick Start

```bash
# 1. Clone and enter project
git clone <repo-url>
cd children_english_learner

# 2. Get dependencies
flutter pub get

# 3. Run analysis
flutter doctor

# 4. Run tests
flutter test

# 5. Run app (pick a device)
flutter devices          # List available devices
flutter run -d <device> # Run on specific device
```

## Environment Check Script

Run this to check all prerequisites:

```bash
flutter doctor
```

Address all items marked ❌ before proceeding.

## API Keys Setup

This app uses Tencent Cloud for speech assessment and translation. Keys are passed at build time via `--dart-define`:

```bash
# Android
flutter run -d android --dart-define=TENCENT_APP_ID=xxx \
  --dart-define=TENCENT_SECRET_ID=xxx \
  --dart-define=TENCENT_SECRET_KEY=xxx \
  --dart-define=TENCENT_TOKEN=xxx

# Or create a .env file (DO NOT commit this file)
TENCENT_APP_ID=xxx
TENCENT_SECRET_ID=xxx
TENCENT_SECRET_KEY=xxx
TENCENT_TOKEN=xxx
```

**Important**: Never commit `.env` files. They are blocked by hook.

## Device Connection

### Android Phone (Wireless)
```bash
# 1. Enable USB debugging + Wireless debugging on phone
# 2. Connect via USB once, then:
adb tcpip 5555
adb connect <phone-ip>:5555

# 3. Verify
adb devices
# Should show: <phone-ip>:5555 device
```

### Android Emulator
```bash
# List emulators
flutter emulators

# Run specific emulator
flutter run -d <emulator-id>
```

## Running the App

### Android
```bash
# Debug build
flutter run -d android

# Release build (requires signing config)
flutter build apk --obfuscate --split-debug-info=./debug-info/
```

### Desktop
```bash
flutter run -d windows
# or
flutter run -d linux
```

## Testing

```bash
# All tests
flutter test

# With coverage
flutter test --coverage

# Single test file
flutter test test/services/sentence_repository_test.dart

# Specific test by name
flutter test --name "initializes database"
```

## Troubleshooting

| Problem | Solution |
|---------|----------|
| `flutter: command not found` | Add Flutter to PATH: `export PATH="$PATH:/path/to/flutter/bin"` |
| Android SDK not found | Download Android Studio or command-line tools |
| Emulator won't start | Enable VT-x in BIOS, ensure HAXM installed |
| App crashes on launch | Check `flutter logs` for native exceptions |
| Tests fail on desktop | Ensure `sqflite_common_ffi` initialized in test setup |

## Verification Checklist

- [ ] `flutter doctor` shows no ❌ for Android toolchain
- [ ] `flutter test` passes
- [ ] `flutter run -d <device>` launches app
- [ ] TTS plays audio (check speaker)
- [ ] Speech assessment works (requires API keys)
- [ ] Database persists between sessions

## Invocation

User-only. Run when onboarding or troubleshooting environment issues:
```
/setup-dev
```
