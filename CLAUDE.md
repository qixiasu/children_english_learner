# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

**口语喵 (Spoken Cat)** — A Flutter children's English learning app with speech assessment, gamification, and progress tracking. Listen-and-repeat exercises across 7 categories with star ratings, streak tracking, and badges.

## Commands

```bash
# Run the app
flutter run -d windows
flutter run -d android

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
│   ├── speech_assessment_service.dart  # Abstract interface + factory (Azure or local)
│   ├── azure_assessment_service.dart   # Azure Speech API assessment
│   └── local_assessment_service.dart   # Offline fallback assessment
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
- **Speech assessment**: Abstract interface + factory pattern. Falls back to encouraging local assessment when Azure fails.
- **Navigation**: GoRouter with 7 routes, no nested navigation.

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

Azure Speech API keys are passed via `--dart-define` at build time (not committed):
```
--dart-define=AZURE_SPEECH_KEY=xxx --dart-define=AZURE_SPEECH_REGION=eastasia
```

## Testing

10 test files under `test/`. Uses `flutter_test` + `mocktail`. No widget/integration tests yet. Database tests use `sqflite_common_ffi` for in-process SQLite.
