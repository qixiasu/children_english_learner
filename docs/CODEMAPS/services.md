<!-- Generated: 2026-05-01 | Files scanned: 35 | Token estimate: ~700 -->

# Service Layer

No backend server — all logic runs locally. Cloud APIs used for speech assessment only.

## Service Map

```
AudioService          → just_audio (playback) + record (recording)
SpeechAssessmentService → Azure or Local (factory pattern)
DatabaseService       → sqflite (SQLite, singleton)
SentenceRepository    → wraps DatabaseService (data access logic)
GameService           → wraps DatabaseService (gamification logic)
```

## AudioService (`lib/services/audio_service.dart`)

- `playSentence(audioPath)` — assets or local file playback
- `recordUserSpeech({maxDurationSeconds})` — 16kHz mono WAV, auto-stop timer
- `stopRecording()` / `stopPlayback()` / `dispose()`
- **Inner class**: `AudioRecording` (filePath, duration, sampleRate, channels)
- **Configures**: `AudioSession` (play+record, Bluetooth, speaker)

## SpeechAssessmentService

### Interface (`lib/services/speech_assessment_service.dart`)

```dart
abstract class SpeechAssessmentService {
  Future<AssessmentResult> assessPronunciation({...});
  Future<void> dispose();
}
```

### Factory

| Provider | Implementation | Status |
|----------|---------------|--------|
| `ApiProvider.azure` | `AzureAssessmentService` | Implemented |
| `ApiProvider.local` | `LocalAssessmentService` | Implemented |
| `ApiProvider.google` | — | UnimplementedError |
| `ApiProvider.iflytek` | — | UnimplementedError |

### AzureAssessmentService (`lib/services/azure_assessment_service.dart`)

- POST WAV to Azure Cognitive Services speech assessment endpoint
- Sends `HundredMark`, `Phoneme` granularity, miscue detection
- API key from `--dart-define=AZURE_SPEECH_API_KEY`
- Falls back to `LocalAssessmentService` on network failure

### LocalAssessmentService (`lib/services/local_assessment_service.dart`)

- 100% offline, instant, zero-cost
- Generates encouraging pseudo-random scores (60-95 range)
- Score based on recording duration + small jitter
- Children-encouragement focused, not precise evaluation

## DatabaseService (`lib/services/database_service.dart`)

Singleton SQLite via `sqflite` + `sqflite_common_ffi` (desktop).

### Query Methods

| Method | SQL Pattern |
|--------|------------|
| `getSentencesByCategory` | `WHERE category = ? ORDER BY difficulty, created_at` |
| `getSentencesByCategoryAndDifficulty` | `WHERE category = ? AND difficulty = ?` |
| `getAllCategories` | `SELECT DISTINCT category ORDER BY category` |
| `searchSentences` | `LIKE '%query%'` on text + keywords |
| `getRecommendedSentences` | `ORDER BY RANDOM() LIMIT ?` |
| `getRandomSentences` | Random with optional category filter |
| `updateUserProgress` | Upsert: INSERT or UPDATE with practice_count++ |
| `getUserProgress` | JOIN game_data + user_progress + sentences |
| `updateGameData` | Upsert with ConflictAlgorithm.replace |
| `exportUserData` | Full user data as JSON |

## SentenceRepository (`lib/services/sentence_repository.dart`)

Wraps `DatabaseService`. Key additions over raw queries:
- `initialize()` — auto-seed from `assets/data/sentences.json` on empty DB
- `addCustomSentence()` — input validation + UUID generation
- `getSentencesGroupedByCategory()` — `Map<String, List<Sentence>>`

## GameService (`lib/services/game_service.dart`)

Business logic for gamification:
- `updateProgress()` — score→stars, streak calc, badge check
- `getBadgesWithStatus()` — all 5 predefined badges + unlock status
- `getProgressStats()` — aggregate dashboard stats
