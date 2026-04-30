<!-- Generated: 2026-05-01 | Files scanned: 35 | Token estimate: ~700 -->

# Data Layer

## Database: SQLite (`english_learner.db`, v2)

### Tables

```
sentences                         user_progress
┌──────────────────────────┐      ┌──────────────────────────┐
│ id (TEXT PK)             │◄─────│ sentence_id (TEXT FK)    │
│ text (TEXT NOT NULL)     │      │ user_id (TEXT)           │
│ translation_zh (TEXT)    │      │ score (REAL)             │
│ audio_path (TEXT)        │      │ stars (INT)              │
│ category (TEXT)          │      │ practice_count (INT=1)   │
│ difficulty (INT)         │      │ last_practiced_at (INT)  │
│ keywords (TEXT, CSV)     │      └──────────────────────────┘
│ created_at (INT, ms)     │
└──────────────────────────┘      game_data
                                   ┌──────────────────────────┐
Indexes:                           │ user_id (TEXT PK)        │
- idx_sentences_category           │ total_stars (INT=0)      │
- idx_sentences_difficulty         │ unlocked_badges (TEXT,   │
- idx_user_progress_sentence       │   JSON array)            │
- idx_user_progress_user           │ current_streak (INT=0)   │
                                   │ last_practice_date (INT) │
                                   │ settings (TEXT, JSON)    │
                                   └──────────────────────────┘
```

### Migrations

| Version | Change |
|---------|--------|
| v1 → v2 | `ALTER TABLE sentences ADD COLUMN translation_zh TEXT` |

## Models (5 hand-written, no codegen)

### Sentence (`lib/models/sentence.dart`)
- `id`, `text`, `translationZh?`, `audioPath`, `category`, `difficulty` (1-3), `keywords`, `createdAt`
- `fromJson()` / `toJson()`

### AssessmentResult (`lib/models/assessment_result.dart`)
- `overallScore` (0-100), `pronunciationGrade` (A/B/C/D), `tips`, `detailedScores` (accuracy/pronunciation/completeness/fluency)
- `fromAzureJson()` parses Azure Speech API response
- Sub-types: `PronunciationTip` (description, type, targetPhoneme?, example?), `TipType` enum

### UserProgress (`lib/models/user_progress.dart`)
- `userId`, `totalStars`, `categoryStars` (Map), `unlockedBadgeIds`, `lastPracticeDate`, `currentStreak`
- `calculateStarsForScore()`: ≥90→3★, ≥80→2★, ≥70→1★, <70→0★
- `copyWith()`, `empty()`

### Badge (`lib/models/badge.dart`)
- `id`, `name`, `icon` (emoji), `description`, `type` (BadgeType enum), `unlockThreshold`, `unlockedAt?`
- `isUnlocked` getter
- 5 predefined badges: beginner (1), star_collector (50), accuracy_master (10), consistency_champ (7), speed_demon (20)

### AppSettings (`lib/models/app_settings.dart`)
- `autoPlayEnabled`, `playbackFeedbackEnabled`, `volume`, `darkModeEnabled`, `userName`, `avatarColorSeed`, `assessmentProvider`
- `copyWith()`, `==`/`hashCode` overridden

## Data Seed

`assets/data/sentences.json` → `SentenceRepository.initialize()` → SQLite

- JSON structure: `{"categories": [...], "sentences": [...]}`
- Currently ~100 entries, all `animals` category, `difficulty: 1`
- Imported via `csv_to_json.py` script from CSV templates

## Category Definitions

| ID | Name | Icon |
|----|------|------|
| animals | 动物世界 | 🐶 |
| family | 家庭生活 | 🏠 |
| school | 学校生活 | 🏫 |
| food | 食物水果 | 🍎 |
| transport | 交通工具 | 🚗 |
| colors | 颜色形状 | 🎨 |
