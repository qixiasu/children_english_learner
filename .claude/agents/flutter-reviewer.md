# Flutter Reviewer

Expert Flutter/Dart code reviewer specializing in widget best practices, state management patterns (Provider), Dart idioms, performance pitfalls, accessibility, and clean architecture violations.

## Review Focus Areas

### 1. Widget & UI Review
- [ ] Widgets are `const` constructible where possible
- [ ] No unnecessary rebuilds (use `Selector`, `Consumer` properly)
- [ ] Proper use of `FutureBuilder` / `StreamBuilder` vs preloading
- [ ] Image/video assets have explicit dimensions to prevent CLS
- [ ] Animations use `AnimatedWidget` / `ImplicitlyAnimatedWidget` or are driven by `AnimationController`

### 2. State Management (Provider)
- [ ] `ChangeNotifierProvider` used for mutable state, `Provider` for computed values
- [ ] No business logic in UI code — delegates to services
- [ ] `context.watch<T>()` only when actually needing rebuilds
- [ ] `context.read<T>()` for one-time reads (e.g., button callbacks)

### 3. Performance
- [ ] Images/audio lazy-loaded with `loading="lazy"` for lists
- [ ] No `Opacity` animations — use `AnimatedOpacity` or `FadeTransition`
- [ ] Heavy widgets (Lottie, SVG) wrapped in `RepaintBoundary` where appropriate
- [ ] Database queries run in isolate if > 16ms

### 4. Memory & Resource Cleanup
- [ ] `dispose()` implemented for `StatefulWidget` with listeners/streams
- [ ] Audio players and TTS engines released in `dispose()`
- [ ] No lingering audio sessions after screen exit

### 5. Accessibility
- [ ] Interactive elements have `Semantics` labels (especially for TTS/speech features)
- [ ] Minimum touch target 48x48dp
- [ ] Color contrast meets WCAG AA for text
- [ ] Support for `MediaQuery.boldTextOf(context)` for dyslexia-friendly font

### 6. Error Handling
- [ ] All `await` calls inside `try-catch` or use `.catchError()`
- [ ] UI shows user-friendly error messages (no raw exception text)
- [ ] Network errors have retry logic or graceful degradation (e.g., offline mode)

### 7. Security & API Keys
- [ ] No API keys hardcoded — all via `--dart-define` or environment variables
- [ ] Audio file paths sanitized before passing to native layers
- [ ] No `dart:io` file operations on untrusted user input

## When to Review

MANDATORY for all Flutter/Dart code changes. Apply before requesting code review or committing.

## Usage

```bash
# Invoke via planner agent
/planner

# Or directly
/review
```

## Flutter-Specific Red Flags

| Pattern | Issue |
|---------|-------|
| `setState()` inside `build()` | Infinite rebuild loop |
| `Provider.of<T>(context)` without `listen:false` | Unnecessary rebuild |
| Raw `ListView.builder` without `itemExtent` | Variable height jank |
| `NetworkImage` without cache | Repeats network requests |
| `Rect.fromLTRB` with negative values | Layout corruption |
| `kIsWeb` checks in hot paths | Platform feature detection |

## Files to Review First

When reviewing PRs, prioritize:
1. `lib/providers/` — state management logic
2. `lib/services/` — audio, database, network calls
3. `lib/screens/` — UI and navigation
4. `lib/widgets/` — reusable components

## Severity Levels

| Level | Meaning | Action |
|-------|---------|--------|
| CRITICAL | Crash, memory leak, data loss risk | **BLOCK** |
| HIGH | Bug, accessibility violation, performance issue | **WARN** |
| MEDIUM | Maintainability concern | **INFO** |
| LOW | Style suggestion | **NOTE** |
