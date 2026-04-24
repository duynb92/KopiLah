# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

**CoffeeMate** is a SwiftUI-based iOS app that displays coffee types and their international equivalents. The app features adaptive layouts for both iPhone and iPad, powered by a local SQLite database.

## Architecture

The app follows MVVM architecture with adaptive UI handling:

### Directory Structure
- **CoffeeMate/**: Main app source directory
  - **Models/** (`Coffee.swift`, `Country.swift`, `CoffeeEquivalent.swift`, `CoffeeTranslation.swift`): Data structures representing database entities
  - **ViewModels/** (`CoffeeListViewModel.swift`, `CoffeeTranslationViewModel.swift`): State management with `@Published` properties
  - **Services/** (`DatabaseManager.swift`): Singleton managing SQLite read-only database
  - **ContentView.swift**: Contains `CoffeeListView`, `CoffeeTranslationView`, and row components
  - **RootSplitView.swift**: Adaptive layout controller (NavigationSplitView for iPad, NavigationStack for iPhone)
  - **CoffeeMateApp.swift**: App entry point
  - **Assets.xcassets/**: App icons and color sets
  - **coffee_guide_db.db**: Bundled SQLite database (read-only)

### Database
- SQLite database with tables: `canonical_coffee`, `coffee_equivalent`, `country`
- Accessed via `DatabaseManager.shared` singleton
- Uses SQLite Swift library (SPM dependency, no CocoaPods)
- All queries run async on background thread using `Task.detached(priority: .userInitiated)`
- Returns empty arrays on query errors

### Navigation & Views
- **RootSplitView**: Detects `horizontalSizeClass` to choose layout
  - iPad (regular): `NavigationSplitView` with sidebar + detail pane
  - iPhone (compact): `NavigationStack` with push navigation
- **CoffeeListView**: Master list with search, handles selection binding for split view
- **CoffeeTranslationView**: Detail view loading equivalents when coffee selection changes via `.task(id: coffee.id)`
- **Row components**: Display flag emojis (country codes → Unicode scalar base 127397) and composition indicators

### Key Models
All models conform to `Identifiable` and `Hashable` (for navigation and selection bindings):
- **Coffee**: `id` is Int from database
- **Country**: `id` is Int from database
- **CoffeeEquivalent**: `id` is Int from database
- **CoffeeTranslation**: `id` is UUID (kept for future use)

## Build & Test Commands

### Building & Running
```bash
# Open project in Xcode
open CoffeeMate.xcodeproj

# Build for Debug
xcodebuild -project CoffeeMate.xcodeproj -scheme CoffeeMate -configuration Debug build

# Build for iOS Simulator
xcodebuild -project CoffeeMate.xcodeproj -scheme CoffeeMate -configuration Debug -sdk iphonesimulator build

# Run on simulator
xcodebuild -project CoffeeMate.xcodeproj -scheme CoffeeMate -configuration Debug -sdk iphonesimulator install
```

### Running Tests
```bash
# Run all tests
xcodebuild -project CoffeeMate.xcodeproj -scheme CoffeeMate test

# Run only unit tests
xcodebuild -project CoffeeMate.xcodeproj -scheme CoffeeMate -only-testing CoffeeMateTests test

# Run only UI tests
xcodebuild -project CoffeeMate.xcodeproj -scheme CoffeeMate -only-testing CoffeeMateUITests test

# Run specific test
xcodebuild -project CoffeeMate.xcodeproj -scheme CoffeeMate -only-testing CoffeeMateTests/CoffeeMateTests/testExample test
```

## Key Technical Details

### iOS Requirements
- Minimum deployment target: iOS 17.6
- Swift 5.0
- SwiftUI framework (no UIKit)

### Data Flow
1. **RootSplitView** selects layout based on size class
2. **CoffeeListView** loads all coffees from `DatabaseManager` on appear
3. **CoffeeTranslationView** loads equivalents when coffee selection changes
4. All database queries are async, with `@MainActor` ensuring UI updates on main thread

### UI Patterns
- `NavigationSplitView` (iPad) with dynamic columns
- `NavigationStack` with `.navigationDestination(for: Coffee.self)` (iPhone)
- `.task(id:)` modifier for reactive data loading (preferred over `.onAppear`)
- `StateObject` for lifecycle-managed ViewModels
- `ContentUnavailableView` for empty/error states
- Flag emojis from country code conversion
- Composition indicators (percentages shown as labeled icons)

### Database Access Pattern
```swift
// Always use the shared singleton
let coffees = await DatabaseManager.shared.fetchAllCoffees()
let equivalents = await DatabaseManager.shared.fetchEquivalents(forCoffeeId: coffeeId)
```

## Testing Notes

### Unit Tests
- Located in `CoffeeMateTests/`
- Currently contain template implementations — expand with actual test coverage
- Import `@testable import CoffeeMate` to access internal types

### UI Tests
- Located in `CoffeeMateUITests/`
- Currently contain template implementations
- Use `XCUIApplication()` for app launch and interaction testing
- Consider adding accessibility identifiers to UI for testability: `.accessibilityIdentifier("element_id")`

## Bundle Resources
- **coffee_guide_db.db**: Must be added to "Copy Bundle Resources" build phase
- **Assets.xcassets**: Contains app icons and color sets
- If database is missing, the app displays "No Coffees Found" with a helpful error message

## Common Issues & Debugging

### "No Coffees Found" Error
- Verify `coffee_guide_db.db` exists in bundle (check Xcode target membership)
- Check console logs — `DatabaseManager` prints connection status
- Ensure database file is in `CoffeeMate/coffee_guide_db.db`

### Type Mismatch on Navigation
- Coffee model uses Int `id` from database
- `.navigationDestination(for: Coffee.self)` must receive Coffee objects, not other types

### iPad/iPhone Layout Issues
- The layout respects `horizontalSizeClass` — requires actual iPad or iPad simulator
- iPhone simulator will always use compact (NavigationStack) layout

### `.task()` Runs Unexpectedly
- Each unique `id` value triggers a new task execution
- When tracking selection, wrap logic to prevent redundant loads

### Database Empty in Tests
- Tests may lack bundle access to the database file
- Solution: Add database file to test target membership or mock `DatabaseManager`

## Workflow Notes

### Adding a New View
1. Create `.swift` file in appropriate directory (or extend ContentView.swift)
2. Use `@StateObject private var viewModel = ViewModel()` for state
3. Use `.task(id: someId) { await viewModel.loadData() }` for data loading
4. For iPad split view integration, add `@Binding var selectedItem: Item?` parameter

### Querying the Database
- Always use `DatabaseManager.shared` (singleton)
- Queries return empty arrays on error — check console logs
- Database is read-only; to add data, regenerate the database file and update the bundle
