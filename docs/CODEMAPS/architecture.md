<!-- Generated: 2026-05-01 | Files scanned: 35 | Token estimate: ~600 -->

# System Architecture

**口语喵 (Spoken Cat)** — Flutter children's English learning app. Single-frontend mobile architecture with local SQLite storage and cloud speech assessment.

## Architecture Diagram

```
┌─────────────────────────────────────────────────┐
│                   7 Screens                      │
│  Splash → Home → Learning / LearningPlan        │
│           → Progress → Badges → Settings         │
└──────────┬──────────────────┬───────────────────┘
           │ reads/writes     │ reads
           ▼                  ▼
┌──────────────────┐  ┌──────────────────┐
│   AppProvider    │  │   GoRouter (7     │
│  (ChangeNotifier)│  │   flat routes)    │
└───┬──────┬───────┘  └──────────────────┘
    │      │
    ▼      ▼
┌──────────────┐  ┌──────────────────────┐
│ GameService  │  │ SentenceRepository   │
│ (stars,      │  │ (seed, query,        │
│  badges,     │  │  search)             │
│  streaks)    │  └──────────┬───────────┘
└──────┬───────┘             │
       │                     ▼
       │          ┌──────────────────┐
       └─────────►│ DatabaseService  │◄── assets/data/sentences.json
                  │ (SQLite, v2)     │    (auto-seed on first launch)
                  └──────────────────┘

Speech Flow:
LearningScreen → AudioService(record) → SpeechAssessmentService
  ├── AzureAssessmentService (cloud, Dio HTTP)
  └── LocalAssessmentService (offline fallback)
```

## Layer Boundaries

| Layer | Files | Responsibility |
|-------|-------|---------------|
| UI | 7 screens + 6 widgets | Display, user interaction |
| State | `app_provider.dart` | Single ChangeNotifier, all app state |
| Business | `game_service.dart`, `sentence_repository.dart` | Gamification rules, data access |
| Data | `database_service.dart` | SQLite CRUD, migrations |
| External | `azure_assessment_service.dart`, `audio_service.dart` | Cloud API, audio HW |

## Key Patterns

- **State**: Provider + ChangeNotifier, no DI framework
- **Speech**: Abstract `SpeechAssessmentService` + factory (Azure/local)
- **DB**: Singleton `DatabaseService` with schema migration
- **Data seed**: `SentenceRepository.initialize()` auto-imports from JSON when DB empty
