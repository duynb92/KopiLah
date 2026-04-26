//
//  CoffeeMateTests.swift
//  CoffeeMateTests
//
//  Created by Duy on 5/1/26.
//

import XCTest
import AVFoundation
@testable import CoffeeMate

// MARK: - CountryLanguageMapper Tests

final class CountryLanguageMapperTests: XCTestCase {

    func testCommonCountryCodes() {
        XCTAssertEqual(CountryLanguageMapper.languageCode(for: "IT"), "it-IT")
        XCTAssertEqual(CountryLanguageMapper.languageCode(for: "VN"), "vi-VN")
        XCTAssertEqual(CountryLanguageMapper.languageCode(for: "JP"), "ja-JP")
        XCTAssertEqual(CountryLanguageMapper.languageCode(for: "FR"), "fr-FR")
        XCTAssertEqual(CountryLanguageMapper.languageCode(for: "DE"), "de-DE")
        XCTAssertEqual(CountryLanguageMapper.languageCode(for: "US"), "en-US")
        XCTAssertEqual(CountryLanguageMapper.languageCode(for: "BR"), "pt-BR")
        XCTAssertEqual(CountryLanguageMapper.languageCode(for: "KR"), "ko-KR")
        XCTAssertEqual(CountryLanguageMapper.languageCode(for: "CN"), "zh-CN")
    }

    func testMultiLanguageCountryOverrides() {
        XCTAssertEqual(CountryLanguageMapper.languageCode(for: "HK"), "zh-HK")
        XCTAssertEqual(CountryLanguageMapper.languageCode(for: "TW"), "zh-TW")
        XCTAssertEqual(CountryLanguageMapper.languageCode(for: "SG"), "en-SG")
        XCTAssertEqual(CountryLanguageMapper.languageCode(for: "MO"), "zh-MO")
    }

    func testArabicCountries() {
        XCTAssertEqual(CountryLanguageMapper.languageCode(for: "SA"), "ar-SA")
        XCTAssertEqual(CountryLanguageMapper.languageCode(for: "EG"), "ar-EG")
        XCTAssertEqual(CountryLanguageMapper.languageCode(for: "AE"), "ar-AE")
    }

    func testCaseInsensitivity() {
        XCTAssertEqual(CountryLanguageMapper.languageCode(for: "it"), "it-IT")
        XCTAssertEqual(CountryLanguageMapper.languageCode(for: "jp"), "ja-JP")
        XCTAssertEqual(CountryLanguageMapper.languageCode(for: "Us"), "en-US")
    }

    func testUnknownCodeFallsBackToEnglish() {
        XCTAssertEqual(CountryLanguageMapper.languageCode(for: "XX"), "en-US")
        XCTAssertEqual(CountryLanguageMapper.languageCode(for: "ZZ"), "en-US")
        XCTAssertEqual(CountryLanguageMapper.languageCode(for: ""), "en-US")
    }
}

// MARK: - SpeechService Tests

class MockSpeechSynthesizer: SpeechSynthesizerProtocol {
    var delegate: (any AVSpeechSynthesizerDelegate)?
    var isSpeaking: Bool = false
    var lastUtterance: AVSpeechUtterance?
    var stopCallCount = 0

    func speak(_ utterance: AVSpeechUtterance) {
        isSpeaking = true
        lastUtterance = utterance
    }

    @discardableResult
    func stopSpeaking(at boundary: AVSpeechBoundary) -> Bool {
        isSpeaking = false
        stopCallCount += 1
        return true
    }
}

final class SpeechServiceTests: XCTestCase {
    var mockSynth: MockSpeechSynthesizer!
    var service: SpeechService!

    override func setUp() {
        mockSynth = MockSpeechSynthesizer()
        service = SpeechService(synthesizer: mockSynth)
    }

    func testSpeakSetsSpeakingState() {
        service.speak(text: "Caffè", countryCode: "IT", equivId: 42)
        XCTAssertTrue(service.isSpeaking)
        XCTAssertEqual(service.speakingId, 42)
        XCTAssertTrue(mockSynth.isSpeaking)
        XCTAssertNotNil(mockSynth.lastUtterance)
    }

    func testStopClearsSpeakingState() {
        service.speak(text: "Caffè", countryCode: "IT", equivId: 42)
        service.stop()
        XCTAssertFalse(service.isSpeaking)
        XCTAssertNil(service.speakingId)
        XCTAssertEqual(mockSynth.stopCallCount, 1)
    }

    func testSpeakStopsPreviousSpeechBeforeStartingNew() {
        service.speak(text: "Caffè", countryCode: "IT", equivId: 1)
        service.speak(text: "Café", countryCode: "FR", equivId: 2)
        XCTAssertEqual(mockSynth.stopCallCount, 1, "First speak should trigger stop before second starts")
        XCTAssertTrue(service.isSpeaking)
        XCTAssertEqual(service.speakingId, 2)
    }

    func testDelegateDidFinishClearsSpeakingState() {
        service.speak(text: "Test", countryCode: "US", equivId: 10)
        service.speechSynthesizer(AVSpeechSynthesizer(), didFinish: AVSpeechUtterance(string: "Test"))
        let exp = expectation(description: "Main queue flush")
        DispatchQueue.main.async { exp.fulfill() }
        wait(for: [exp], timeout: 1.0)
        XCTAssertFalse(service.isSpeaking)
        XCTAssertNil(service.speakingId)
    }

    func testDelegateDidCancelClearsSpeakingState() {
        service.speak(text: "Test", countryCode: "US", equivId: 10)
        service.speechSynthesizer(AVSpeechSynthesizer(), didCancel: AVSpeechUtterance(string: "Test"))
        let exp = expectation(description: "Main queue flush")
        DispatchQueue.main.async { exp.fulfill() }
        wait(for: [exp], timeout: 1.0)
        XCTAssertFalse(service.isSpeaking)
        XCTAssertNil(service.speakingId)
    }

    func testStopOnIdleIsNoop() {
        service.stop()
        XCTAssertFalse(service.isSpeaking)
        XCTAssertNil(service.speakingId)
        XCTAssertEqual(mockSynth.stopCallCount, 1)
    }
}

// MARK: - CoffeeTranslationViewModel Tests

class MockSpeechService: SpeechServiceProtocol {
    var isSpeaking = false
    var speakingId: Int?
    var stopCallCount = 0
    var speakCallCount = 0

    func speak(text: String, countryCode: String, equivId: Int) {
        speakCallCount += 1
        isSpeaking = true
        speakingId = equivId
    }

    func stop() {
        stopCallCount += 1
        isSpeaking = false
        speakingId = nil
    }
}

final class CoffeeTranslationViewModelTests: XCTestCase {
    let sampleCoffee = Coffee(id: 1, name: "Espresso", tasteNotes: "Bold", pctCoffee: 100, pctMilk: 0, pctWater: 0)

    func testLoadEquivalentsCallsStop() async {
        let mockSpeech = MockSpeechService()
        let vm = await MainActor.run {
            CoffeeTranslationViewModel(coffee: sampleCoffee, speechService: mockSpeech)
        }
        await MainActor.run { vm.loadEquivalents() }
        XCTAssertGreaterThan(mockSpeech.stopCallCount, 0, "loadEquivalents must stop active speech")
    }

    func testSortedEquivalentsPreferredFirst() async {
        let mockSpeech = MockSpeechService()
        await MainActor.run {
            let vm = CoffeeTranslationViewModel(coffee: sampleCoffee, speechService: mockSpeech)
            let countryA = Country(id: 1, code: "IT", name: "Italy")
            let countryB = Country(id: 2, code: "FR", name: "France")
            let equivA = CoffeeEquivalent(id: 10, countryId: 1, coffeeId: 1, localName: "Caffè", cultureType: "modern_espresso", confidence: "Exact", notes: nil)
            let equivB = CoffeeEquivalent(id: 11, countryId: 2, coffeeId: 1, localName: "Café", cultureType: "modern_espresso", confidence: "High", notes: nil)
            vm.equivalents = [(equivalent: equivB, country: countryB), (equivalent: equivA, country: countryA)]
            let sorted = vm.sortedEquivalents(preferredIds: [1])
            XCTAssertEqual(sorted.first?.country.id, 1, "Preferred country should sort first")
        }
    }

    func testVisibleEquivalentsShowOnlyFavoritesFilters() async {
        let mockSpeech = MockSpeechService()
        await MainActor.run {
            let vm = CoffeeTranslationViewModel(coffee: sampleCoffee, speechService: mockSpeech)
            let countryA = Country(id: 1, code: "IT", name: "Italy")
            let countryB = Country(id: 2, code: "FR", name: "France")
            let equivA = CoffeeEquivalent(id: 10, countryId: 1, coffeeId: 1, localName: "Caffè", cultureType: "modern_espresso", confidence: "Exact", notes: nil)
            let equivB = CoffeeEquivalent(id: 11, countryId: 2, coffeeId: 1, localName: "Café", cultureType: "modern_espresso", confidence: "High", notes: nil)
            vm.equivalents = [(equivalent: equivA, country: countryA), (equivalent: equivB, country: countryB)]

            let filtered = vm.visibleEquivalents(preferredIds: [1], showOnlyFavorites: true)
            XCTAssertEqual(filtered.count, 1)
            XCTAssertEqual(filtered.first?.country.id, 1)
        }
    }

    func testVisibleEquivalentsShowAllWhenFlagOff() async {
        let mockSpeech = MockSpeechService()
        await MainActor.run {
            let vm = CoffeeTranslationViewModel(coffee: sampleCoffee, speechService: mockSpeech)
            let countryA = Country(id: 1, code: "IT", name: "Italy")
            let countryB = Country(id: 2, code: "FR", name: "France")
            let equivA = CoffeeEquivalent(id: 10, countryId: 1, coffeeId: 1, localName: "Caffè", cultureType: "modern_espresso", confidence: "Exact", notes: nil)
            let equivB = CoffeeEquivalent(id: 11, countryId: 2, coffeeId: 1, localName: "Café", cultureType: "modern_espresso", confidence: "High", notes: nil)
            vm.equivalents = [(equivalent: equivA, country: countryA), (equivalent: equivB, country: countryB)]

            let all = vm.visibleEquivalents(preferredIds: [1], showOnlyFavorites: false)
            XCTAssertEqual(all.count, 2)
            XCTAssertEqual(all.first?.country.id, 1, "Preferred country should still sort first")
        }
    }

    func testVisibleEquivalentsEmptyWhenNoFavoritesMatch() async {
        let mockSpeech = MockSpeechService()
        await MainActor.run {
            let vm = CoffeeTranslationViewModel(coffee: sampleCoffee, speechService: mockSpeech)
            let countryA = Country(id: 1, code: "IT", name: "Italy")
            let equivA = CoffeeEquivalent(id: 10, countryId: 1, coffeeId: 1, localName: "Caffè", cultureType: "modern_espresso", confidence: "Exact", notes: nil)
            vm.equivalents = [(equivalent: equivA, country: countryA)]

            let empty = vm.visibleEquivalents(preferredIds: [], showOnlyFavorites: true)
            XCTAssertTrue(empty.isEmpty)
        }
    }
}
