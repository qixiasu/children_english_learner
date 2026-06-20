# Test Writer

Generate comprehensive unit and integration tests for the Flutter project.

## Test Coverage Target

Minimum 80% coverage. Priority areas:
1. `services/` — all service classes
2. `models/` — data models with fromJson/toJson
3. `providers/` — state management logic

## Test Structure (AAA Pattern)

```dart
test('description of expected behavior', () {
  // Arrange - set up mocks and inputs
  final mockDb = MockDatabaseService();
  when(() => mockDb.query(any())).thenAnswer((_) async => []);

  // Act - call the method under test
  final repo = SentenceRepository(mockDb);
  final result = await repo.getSentencesByCategory('animals');

  // Assert - verify the outcome
  expect(result, isA<List<Sentence>>());
  expect(result.length, 0);
});
```

## Testing Services

### DatabaseService
```dart
// Use sqflite_common_ffi for in-process testing
setUpAll(() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;
});
```

### AudioService
- Mock `just_audio` player state
- Test audio loading, playback, and cleanup
- Test error handling for missing files

### SpeechAssessmentService
- Mock HTTP responses for Tencent API
- Test score parsing and error handling
- Test fallback to LocalAssessmentService

### TranslationService
- Mock Tencent TMT API responses
- Test cache behavior (in-memory only)
- Test error handling

## Testing Models

Each model needs:
- `fromJson` roundtrip test
- `toJson` roundtrip test
- Edge case: missing/null fields
- Edge case: invalid field types

## Coverage Report

```bash
flutter test --coverage
genhtml coverage/lcov.info -o coverage/html
# View: open coverage/html/index.html
```

## When to Run

Generate tests when:
- Writing a new service or model
- Fixing a bug (write failing test first)
- Adding a feature to existing service

## Severity

If coverage drops below 80%, BLOCK the PR.

## Invocation

Claude-only. Triggered automatically by TDD workflow.
