<!-- Generated: 2026-05-01 | Files scanned: 35 | Token estimate: ~500 -->

# Dependencies

## External Services

| Service | Library | Purpose | Config |
|---------|---------|---------|--------|
| Azure Cognitive Services | `dio` (HTTP) | Pronunciation assessment | `--dart-define=AZURE_SPEECH_API_KEY` |
| SQLite (mobile) | `sqflite` | Local database | `english_learner.db` |
| SQLite (desktop) | `sqflite_common_ffi` | Desktop dev support | FFI init in `main()` |

## Runtime Packages

| Category | Package | Version |
|----------|---------|---------|
| **State** | provider | ^6.0.0 |
| **Navigation** | go_router | ^14.0.0 |
| **Audio** | just_audio, just_audio_windows, record, audio_session | various |
| **Database** | sqflite, sqflite_common_ffi, path | various |
| **Storage** | shared_preferences, path_provider | ^2.x |
| **Networking** | dio, http | ^5.0.0 / ^1.1.0 |
| **UI** | lottie, flutter_svg | ^2.x |
| **Utils** | uuid, intl, permission_handler | various |

## Dev Dependencies

| Package | Purpose |
|---------|---------|
| `flutter_test` | Test framework |
| `mocktail` | Mocking (no codegen) |
| `flutter_lints` | Lint rules |

## Audio Pipeline

```
assets/audio/{category}/*.mp3  →  just_audio (playback)
Microphone (16kHz mono)       →  record (recording)
Raw audio                     →  AudioConverter (WAV header + noise reduction)
WAV file                      →  Dio POST → Azure Speech API
```

## Key Architectural Decisions

- No code generation (`freezed`, `json_serializable`, `build_runner`)
- No DI framework (manual instantiation in `app.dart`)
- No analytics / crash reporting SDKs
- No CI for PR builds (CI only on push to `main`)
- Release signing: debug keystore (TODO: production signing)
