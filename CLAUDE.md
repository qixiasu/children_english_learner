# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

**口语喵 (Spoken Cat)** — A Flutter children's English learning app with speech assessment, gamification, and progress tracking. Listen-and-repeat exercises across 7 categories with star ratings, streak tracking, and badges.

## Commands

```bash
# === 手机开发（热重载） ===
# 一键启动脚本（需先ADB连接手机）
scripts\dev_run.bat

# 手动启动到Android手机
flutter run -d android --dart-define=AZURE_SPEECH_API_KEY=your_key

# 热重载快捷键（flutter run 运行中）：
#   r  = hot reload（秒级UI更新）
#   R  = hot restart（5秒重启应用）
#   q  = 退出

# === ADB无线调试（告别USB线） ===
# 1. 手机开启：开发者选项 → USB调试 + 无线调试
# 2. USB连接一次后，切换到无线：
adb tcpip 5555
adb connect <手机IP>:5555
# 3. 验证：
adb devices

# === 桌面开发 ===
flutter run -d windows

# Run all tests
flutter test

# Run tests with coverage
flutter test --coverage

# Run a single test file
flutter test test/services/sentence_repository_test.dart

# Run a specific test (by name)
flutter test --name "initializes database"

# Static analysis
dart analyze

# Format code
dart format .

# Build APK
flutter build apk --obfuscate --split-debug-info=./debug-info/

# Generate app icons
flutter pub run flutter_launcher_icons
```

## Code Architecture

```
lib/
├── main.dart                    # Entry point, initializes sqflite FFI for desktop
├── app.dart                     # Root widget — Provider setup, GoRouter, theme
├── models/                      # Immutable data models, hand-written fromJson/toJson
├── providers/
│   └── app_provider.dart        # Single ChangeNotifier — all global state
├── services/
│   ├── database_service.dart    # SQLite singleton (sqflite + FFI for desktop)
│   ├── sentence_repository.dart  # Repository wrapping DatabaseService, auto-seeds from JSON
│   ├── audio_service.dart       # Audio playback (just_audio) and recording
│   ├── speech_assessment_service.dart  # Abstract interface + factory
│   ├── tencent_assessment_service.dart   # Tencent Cloud speech assessment
│   ├── local_assessment_service.dart   # Offline fallback assessment
│   ├── tts_service.dart        # TTS via flutter_tts (online synthesis)
│   └── translation_service.dart  # Tencent Cloud translation API
├── screens/                     # 7 screen widgets (splash, home, learning, learning-plan, progress, badges, settings)
├── widgets/                     # Reusable UI components
├── navigation/
│   └── app_router.dart          # GoRouter: 7 flat routes
├── theme/
│   └── app_theme.dart           # Child-friendly theme (ComicNeue font, rainbow colors)
└── utils/
    ├── constants.dart           # Categories, API key names, config
    └── audio_converter.dart     # WAV conversion utilities
```

## Key Architecture Decisions

- **State management**: Single `ChangeNotifier` (`AppProvider`) via `package:provider`. No DI framework — services instantiated in `app.dart`.
- **Database**: SQLite via `sqflite` with `sqflite_common_ffi` for desktop. Singleton `DatabaseService` with schema migration. Tables: `sentences`, `user_progress`, `game_data`.
- **Data seeding**: `SentenceRepository.initialize()` auto-imports from `assets/data/sentences.json` when database is empty.
- **No code generation**: All models hand-write `fromJson`/`toJson`. No `freezed`, no `json_serializable`, no `build_runner`.
- **Speech assessment**: Abstract interface + factory pattern. Uses Tencent Cloud SOE API for pronunciation assessment.
- **Navigation**: GoRouter with 7 routes, no nested navigation.
- **TTS & Translation**: `TtsService` uses flutter_tts for online TTS. `TranslationService` calls Tencent Cloud TMT API for real-time English→Chinese translation. Both cached in memory only.

## Routes

| Route | Screen | Purpose |
|-------|--------|---------|
| `/` | SplashScreen | Splash → auto-navigate to /home |
| `/home` | HomeScreen | Category grid + free practice |
| `/learning` | LearningScreen | Core learning flow |
| `/learning-plan` | LearningPlanScreen | Custom learning plan |
| `/progress` | ProgressScreen | Statistics |
| `/badges` | BadgesScreen | Badges gallery |
| `/settings` | SettingsScreen | User settings |

## Data Import

Sentences can be batch-imported via CSV → JSON pipeline:

```bash
python scripts/csv_to_json.py scripts/your_sentences.csv
```

This generates `assets/data/sentences.json`. See [scripts/README.md](scripts/README.md) for details. Categories: animals, family, school, food, transport, colors, daily.

## API Keys

Speech assessment and translation keys are passed via `--dart-define` at build time (not committed):
```
--dart-define=TENCENT_APP_ID=xxx --dart-define=TENCENT_SECRET_ID=xxx --dart-define=TENCENT_SECRET_KEY=xxx --dart-define=TENCENT_TOKEN=xxx
```

The app supports both local assessment (offline, no API key needed) and Tencent Cloud assessment (online, requires credentials above).

## Testing

10 test files under `test/`. Uses `flutter_test` + `mocktail`. No widget/integration tests yet. Database tests use `sqflite_common_ffi` for in-process SQLite.
