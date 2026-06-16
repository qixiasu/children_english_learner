# project-conventions

Claude-only skill that encodes the project's coding standards and conventions. Auto-applies to all Claude operations.

## Language

All code, comments, and variable names use **Chinese-friendly English** (English words with Chinese context for variable naming).

## State Management

- Single `AppProvider` (ChangeNotifier) for all global state
- Services injected via constructor in `app.dart`, accessed via `context.read<T>()`
- No nested providers — flat structure only

## Database

- SQLite via `sqflite` with `sqflite_common_ffi` for desktop
- `DatabaseService` singleton with schema migration support
- Tables: `sentences`, `user_progress`, `game_data`
- Auto-seed from `assets/data/sentences.json` on first launch

## API Key Handling

- Keys passed via `--dart-define` at build time
- Never log or print API keys
- Environment: `TENCENT_APP_ID`, `TENCENT_SECRET_ID`, `TENCENT_SECRET_KEY`, `TENCENT_TOKEN`

## Speech Assessment

- Abstract interface + factory pattern: `SpeechAssessmentService`
- Two implementations: `LocalAssessmentService` (offline) and `TencentAssessmentService` (online)
- `SpeechAssessmentServiceFactory` selects implementation based on API key availability

## Routing

- GoRouter with 7 flat routes: `/`, `/home`, `/learning`, `/learning-plan`, `/progress`, `/badges`, `/settings`
- No nested navigation

## Code Style

- All models hand-write `fromJson`/`toJson` — no code generation
- No `freezed`, no `json_serializable`, no `build_runner`
- Prefer `const` constructors
- Max function length: 50 lines
- Max file length: 800 lines

## Testing

- Minimum 80% coverage
- Unit tests for services and models
- Integration tests for critical user flows
- Use `mocktail` for mocking
- Use `sqflite_common_ffi` for in-process SQLite testing

## File Naming

- Components: `PascalCase.tsx` (React) / `PascalCase.dart` (Flutter)
- Hooks: `useCamelCase.ts` (React) / `camel_case.dart` (Flutter)
- Services: `snake_case_service.dart`
- Models: `snake_case_model.dart`
- Tests: `<target>_test.dart`

## Git Conventions

- Branch: `dev` for development, `main` for production
- Commit format: `<type>: <description>` (feat, fix, refactor, docs, test, chore)
- API keys never in commits
- Test coverage report generated after each test run

## Invocation

Claude-only. Automatically loaded at session start. Do not invoke manually.
