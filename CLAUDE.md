# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

**CoffeeMate** is a SwiftUI iOS app (iOS 17.6+) displaying coffee types and their international equivalents. Adaptive layout for iPhone and iPad, powered by a local read-only SQLite database.

## Build & Test Commands

```bash
# Build for simulator
xcodebuild -project CoffeeMate.xcodeproj -scheme CoffeeMate -configuration Debug -sdk iphonesimulator build

# Run unit tests only (fast, no UI tests)
xcodebuild -project CoffeeMate.xcodeproj -scheme CoffeeMate -only-testing CoffeeMateTests -configuration Debug -sdk iphonesimulator -destination 'platform=iOS Simulator,name=iPhone 17' test

# Run a single test class
xcodebuild -project CoffeeMate.xcodeproj -scheme CoffeeMate -only-testing CoffeeMateTests/SpeechServiceTests -configuration Debug -sdk iphonesimulator -destination 'platform=iOS Simulator,name=iPhone 17' test

# Run all tests (unit + UI snapshots)
xcodebuild -project CoffeeMate.xcodeproj -scheme CoffeeMate -destination 'platform=iOS Simulator,name=iPhone 17' test
```

> **Note:** The project uses `PBXFileSystemSynchronizedRootGroup` (Xcode 16). New `.swift` files placed in the correct directory are automatically included in the build — no need to manually add them to the `.xcodeproj`.

## Architecture

MVVM. All ViewModels are `@MainActor ObservableObject`. Shared app-wide state uses the newer `@Observable` macro.

### State management — two patterns in use

| Pattern | Used for | Injected via |
|---|---|---|
| `@Observable` macro | App-wide shared singletons (`CountryPreferences`, `SpeechService`) | `.environment(obj)` → `@Environment(Type.self)` |
| `ObservableObject` + `@Published` | Screen-scoped ViewModels (`CoffeeListViewModel`, `CoffeeTranslationViewModel`) | `@StateObject` owned by the view |

Do **not** mix these: shared state goes in `@Observable` singletons injected at `MainTabView`; per-screen state goes in `ObservableObject` ViewModels.

### Key data flow

```
MainTabView
  ├── .environment(CountryPreferences.shared)
  ├── .environment(SpeechService.shared)
  └── RootSplitView → adapts layout by horizontalSizeClass
        ├── iPad: NavigationSplitView (sidebar + detail pane, reuses CoffeeTranslationView)
        └── iPhone: NavigationStack with .navigationDestination(for: Coffee.self)

CoffeeListView
  └── .onAppear → CoffeeListViewModel.loadCoffees() → DatabaseManager.shared

CoffeeTranslationView  [init-injected with Coffee]
  └── .task(id: coffee.id) → CoffeeTranslationViewModel.loadEquivalents()
        └── DatabaseManager.shared.fetchEquivalents(forCoffeeId:)
        └── speechService.stop()   ← stops audio on coffee change
  └── List → TranslationRow(equivalent:country:isSpeaking:onSpeak:)
        └── onSpeak → SpeechService.shared.speak(text:countryCode:equivId:)
  └── .onDisappear → SpeechService.stop()
```

### Services

- **`DatabaseManager`** — read-only SQLite singleton. Queries run via `Task.detached(priority: .userInitiated)`, return empty arrays on error.
- **`SpeechService`** — `@Observable NSObject` singleton wrapping `AVSpeechSynthesizer`. Exposes `isSpeaking: Bool` and `speakingId: Int?`. Sets AVAudioSession to `.playback` (overrides silent mode). Conforms to `SpeechServiceProtocol` for test injection.
- **`CountryPreferences`** — `@Observable` class. Persists preferred country IDs to `UserDefaults`. Controls sort order in `CoffeeTranslationView`.

### Helpers

- **`CountryLanguageMapper`** — pure `enum` with a static dictionary mapping ISO 3166-1 alpha-2 country codes to BCP 47 language tags for `AVSpeechSynthesisVoice`. Falls back to `en-US`.

### `ContentView.swift` structure

All primary views live in one file: `CoffeeListView`, `CoffeeRow`, `CoffeeTranslationView`, `TranslationRow`. The `TranslationRow` is a pure display component — it receives `isSpeaking: Bool` and `onSpeak: () -> Void` and has no knowledge of `SpeechService`.

## Testing

Unit tests are in `CoffeeMateTests/CoffeeMateTests.swift`. Three test classes:

- **`CountryLanguageMapperTests`** — pure mapping logic, no mocks needed
- **`SpeechServiceTests`** — uses `MockSpeechSynthesizer` (conforms to `SpeechSynthesizerProtocol`) to inject a fake synthesizer; manually fires `AVSpeechSynthesizerDelegate` callbacks to test state transitions
- **`CoffeeTranslationViewModelTests`** — uses `MockSpeechService` (conforms to `SpeechServiceProtocol`) to verify that `loadEquivalents()` calls `stop()`

`CoffeeTranslationViewModel` is `@MainActor` — wrap creation and mutation in `await MainActor.run { }` in async tests.

UI snapshot tests are in `CoffeeMateUITests/`. These use Fastlane's `SnapshotHelper`. Run separately from unit tests; failures here don't indicate unit test regressions.

## Key gotchas

- **`CoffeeTranslationView` init** wraps its ViewModel in a custom `init` to pass `coffee` into `StateObject`. Don't change this pattern — it's required because `StateObject` can't take init parameters inline.
- **iPad split view reuse**: The detail view is reused across selections. `.task(id: coffee.id)` re-fires on each new selection; `SpeechService.stop()` inside `loadEquivalents()` handles stopping audio on selection change.
- **`AVSpeechSynthesizer` in tests**: The synthesizer won't actually speak in the simulator test host. Use `MockSpeechSynthesizer` and call delegate methods directly. Don't expect `isSpeaking` from a real synthesizer to be reliable in tests.
- **Adding new shared state**: Create an `@Observable` class in `Services/`, add `.environment(MyService.shared)` in `MainTabView`, read with `@Environment(MyService.self)` in views.
- **`AVAudioSession`** is iOS-only — wrap any `AVAudioSession` calls in `#if os(iOS)`.
