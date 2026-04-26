# Text-to-Speech Feature Plan

## Goal
Help users pronounce coffee names correctly by adding text-to-speech to the translation detail view using Apple's built-in `AVSpeechSynthesizer`.

## User Requirements
- Trailing speaker icon on each TranslationRow + tap on entire row also speaks
- Derive language/voice from country code (no DB changes)
- Animated speaker icon while speaking
- Basic playback only (no speed controls, no auto-speak)

## Technology: AVSpeechSynthesizer (AVFoundation)

Apple's built-in TTS engine. No third-party dependencies, works offline, supports 50+ languages.

**Key APIs:**
- `AVSpeechSynthesizer` — the speech engine
- `AVSpeechUtterance` — represents text to speak with language, rate, pitch
- `AVSpeechSynthesisVoice(language:)` — select voice by BCP 47 locale tag
- `AVSpeechSynthesizerDelegate` — callbacks for `didStart`, `didFinish`, `didCancel`

**Why this over alternatives:**
| Option | Pros | Cons |
|---|---|---|
| **AVSpeechSynthesizer** | Built-in, offline, 50+ languages, zero cost | Voice quality varies by language |
| Apple's Speech framework | Higher quality voices (iOS 17+) | Primarily for speech *recognition*, not synthesis |
| Third-party (Google TTS, Amazon Polly) | Better voice quality | Requires network, API keys, cost, dependency |

AVSpeechSynthesizer is the right choice: it covers all 250 countries in the DB, works offline, and requires no API keys or extra dependencies.

## Country Code to Language Mapping

Map `Country.code` (ISO 3166-1 alpha-2) to BCP 47 language tag for `AVSpeechSynthesisVoice`:

```swift
// Examples of the mapping:
// "IT" → "it-IT" (Italian)
// "VN" → "vi-VN" (Vietnamese)  
// "JP" → "ja-JP" (Japanese)
// "FR" → "fr-FR" (French)
// "DE" → "de-DE" (German)
// "US" → "en-US" (English)
// "BR" → "pt-BR" (Portuguese)
```

**Strategy:** Use `Locale(identifier:)` to derive the primary language from the country code. For most countries, `Locale.identifier(fromComponents: [NSLocale.Key.countryCode.rawValue: countryCode])` gives us a usable locale. Maintain a small override dictionary for edge cases (e.g., `"HK"` → `"zh-HK"`, `"SG"` → `"en-SG"`).

**Fallback chain:**
1. Try exact locale match (e.g., `it-IT`)
2. Try language-only match (e.g., `it`)
3. Fall back to `en-US`
4. If no voice available at all, disable the speaker button for that row

## Architecture

### New Files

#### 1. `Services/SpeechService.swift`
Singleton wrapping `AVSpeechSynthesizer`. Responsibilities:
- Owns the `AVSpeechSynthesizer` instance
- Implements `AVSpeechSynthesizerDelegate`
- Exposes `@Published var isSpeaking: Bool` and `@Published var currentUtteranceId: String?`
- `speak(text: String, languageCode: String)` — creates utterance, selects voice, speaks
- `stop()` — stops any current speech
- Handles the country-code-to-language mapping internally
- Publishes state changes so views can react

```swift
@MainActor
class SpeechService: NSObject, ObservableObject, AVSpeechSynthesizerDelegate {
    static let shared = SpeechService()
    
    private let synthesizer = AVSpeechSynthesizer()
    @Published var isSpeaking = false
    @Published var speakingId: Int? // equiv_id of the row currently speaking
    
    func speak(text: String, countryCode: String, equivId: Int) { ... }
    func stop() { ... }
    func languageCode(for countryCode: String) -> String { ... }
}
```

#### 2. `Helpers/CountryLanguageMapper.swift`
Pure function/dictionary mapping country codes to BCP 47 language tags:
- Default mapping via `Locale`
- Override dictionary for multi-language countries
- Validation against `AVSpeechSynthesisVoice.speechVoices()`

### Modified Files

#### 3. `ContentView.swift` — `TranslationRow`
Changes:
- Add `@StateObject` or `@EnvironmentObject` reference to `SpeechService`
- Add trailing speaker icon button (SF Symbol: `speaker.wave.2`)
- Animate icon when `speechService.speakingId == equivalent.id` (use `speaker.wave.2` with symbolEffect)
- Add `.onTapGesture` on entire row to trigger speech
- Button and tap gesture both call `speechService.speak(text: equivalent.localName, countryCode: country.code, equivId: equivalent.id)`
- Stop current speech before starting new one (handled by SpeechService)

**Updated row layout:**
```
┌──────────────────────────────────┐
│ 🇮🇹  Italy                        │
│     Caffè                    🔊  │  ← speaker.wave.2 (animates when speaking)
│     Modern  ✅ Exact              │
│     Italian espresso...           │
└──────────────────────────────────┘
      (tap anywhere on row also speaks)
```

#### 4. `ContentView.swift` — `CoffeeTranslationView`
Changes:
- Inject `SpeechService.shared` as `@StateObject` or `@ObservedObject`
- Pass it down to `TranslationRow` (or use `.environmentObject`)
- Stop speech when navigating away (`.onDisappear { speechService.stop() }`)
- Stop speech when coffee selection changes (in `.task(id:)`)

## Implementation Sequence

### Step 1: Create `CountryLanguageMapper`
- Build the country-code-to-language mapping
- Test with the countries in the DB
- Verify voice availability for each mapped language

### Step 2: Create `SpeechService`
- Implement AVSpeechSynthesizer wrapper
- Wire up delegate for isSpeaking state
- Handle speak/stop lifecycle
- Integrate CountryLanguageMapper

### Step 3: Update `TranslationRow`
- Add speaker button (trailing, SF Symbol `speaker.wave.2`)
- Add tap gesture on row
- Connect to SpeechService
- Add animation on speaker icon using `.symbolEffect(.variableColor.iterative, isActive:)` when speaking

### Step 4: Update `CoffeeTranslationView`
- Inject SpeechService
- Stop speech on disappear and coffee change

### Step 5: Test
- Test with various languages (Italian, Vietnamese, Japanese, Arabic, etc.)
- Verify voice fallback when exact locale not available
- Test rapid tapping (stop previous, start new)
- Test iPad split view (changing coffee selection stops previous speech)
- Test with device muted / silent mode

## Edge Cases
- **No voice available for language:** Disable speaker button, show no icon
- **Rapid tapping:** `stop()` before each new `speak()` — AVSpeechSynthesizer handles this
- **Silent mode:** AVSpeechSynthesizer respects the audio session; may need to set `AVAudioSession.category` to `.playback` to speak even in silent mode
- **Row re-use in List:** Speaker animation state tied to `equivId`, so it correctly tracks which row is speaking
- **Navigation away:** `.onDisappear` calls `stop()` to prevent orphaned speech
- **Very long coffee names:** AVSpeechSynthesizer handles long text fine; no truncation needed

## No Database Changes Required
The country code already in the `country` table is sufficient to derive the spoken language. No schema migration needed.
