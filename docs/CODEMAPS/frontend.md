<!-- Generated: 2026-05-01 | Files scanned: 35 | Token estimate: ~800 -->

# Frontend Architecture

## Route Map (GoRouter, 7 flat routes)

```
/          → SplashScreen    (2s delay → auto /home)
/home      → HomeScreen      (category grid + free practice)
/learning  → LearningScreen  (core: play, record, assess)
/learning-plan → LearningPlanScreen (configure random practice)
/progress  → ProgressScreen  (stats dashboard)
/badges    → BadgesScreen    (earned/locked badge grid)
/settings  → SettingsScreen  (preferences, profile)
```

No redirect guards, no nested routes.

## State Management

Single `AppProvider` (ChangeNotifier) via `package:provider`.

```
AppProvider
├── Learning State
│   ├── sentences, currentSentenceIndex, learningStatus
│   ├── lastAssessmentResult, earnedStars
│   └── isRandomLearningMode, plannedSentenceCount
├── Progress State
│   └── userProgress (stars, streaks, badges)
├── Settings State
│   └── settings (AppSettings)
└── Session State
    └── selectedCategoryId, isLoading, isSavingProgress
```

**LearningStatus enum**: `initial → playing → recording → assessing → done`

## Screen Dependencies

| Screen | Key Provider Access | Local Services |
|--------|-------------------|----------------|
| `HomeScreen` | `selectCategory()`, `selectedCategoryId` | — |
| `LearningScreen` | `currentSentence`, `learningStatus`, `lastAssessmentResult` | `AudioService`, `SpeechAssessmentService` |
| `LearningPlanScreen` | `getAllCategories()`, `loadRandomSentences()` | — |
| `ProgressScreen` | `getProgressStats()` | — |
| `BadgesScreen` | `getProgressStats()` | — |
| `SettingsScreen` | `settings`, `updateSettings()`, `reimportAllSentences()` | — |

## Widget Tree (6 reusable widgets)

| Widget | Parameters | Used By |
|--------|-----------|---------|
| `CategoryCard` | id, name, icon, onTap, isSelected | HomeScreen |
| `AudioPlayButton` | onPressed, isPlaying, isLoading | LearningScreen |
| `RecordingButton` | onPressed, isRecording, recordingTime, errorMessage | LearningScreen |
| `LearningProgressIndicator` | currentIndex, total | LearningScreen |
| `AssessmentResultCard` | result (AssessmentResult), onRetry | LearningScreen |
| `StarEarnedAnimation` | stars (0-3), onDismiss | LearningScreen |

## Theme (`lib/theme/app_theme.dart`)

- **Material 3**, forced `ThemeMode.light`
- **Primary**: Green (`#4CAF50`) with color seed generation
- **Font**: `ComicNeue` (child-friendly rounded)
- **Component style**: Large rounded corners (16-24px), elevated cards, bold titles
- **Rainbow palette**: 7 category colors (red→pink)
- **Helpers**: `getCategoryColor()`, `rainbowGradient`, `getScoreColor()`

## Learning Flow (LearningScreen)

```
1. Select category → load sentences
2. Play standard audio (AudioPlayButton → AudioService.playSentence)
3. Record user speech (RecordingButton → AudioService.recordUserSpeech)
4. Assess pronunciation (SpeechAssessmentService.assessPronunciation)
5. Show result (AssessmentResultCard + StarEarnedAnimation)
6. Update progress (AppProvider.setAssessmentResult → GameService.updateProgress)
7. Next sentence or complete learning
```
