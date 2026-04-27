//
//  SpeechService.swift
//  CoffeeMate
//
import AVFoundation
import Foundation

// MARK: - Protocols (for dependency injection and testing)

protocol SpeechSynthesizerProtocol: AnyObject {
    var delegate: (any AVSpeechSynthesizerDelegate)? { get set }
    var isSpeaking: Bool { get }
    func speak(_ utterance: AVSpeechUtterance)
    @discardableResult func stopSpeaking(at boundary: AVSpeechBoundary) -> Bool
}

extension AVSpeechSynthesizer: SpeechSynthesizerProtocol {}

protocol SpeechServiceProtocol: AnyObject {
    var isSpeaking: Bool { get }
    var speakingId: Int? { get }
    func speak(text: String, countryCode: String, equivId: Int)
    func stop()
}

// MARK: - SpeechService

@Observable
final class SpeechService: NSObject, AVSpeechSynthesizerDelegate, SpeechServiceProtocol {
    static let shared = SpeechService()

    private var synthesizer: any SpeechSynthesizerProtocol
    private(set) var isSpeaking = false
    private(set) var speakingId: Int?

    init(synthesizer: any SpeechSynthesizerProtocol = AVSpeechSynthesizer()) {
        self.synthesizer = synthesizer
        super.init()
        self.synthesizer.delegate = self
        configureAudioSession()
    }

    private func configureAudioSession() {
        #if os(iOS)
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio, options: .duckOthers)
        #endif
    }

    func speak(text: String, countryCode: String, equivId: Int) {
        if isSpeaking { stop() }
        let langTag = CountryLanguageMapper.languageCode(for: countryCode)
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = resolvedVoice(for: langTag)
        utterance.rate = AVSpeechUtteranceDefaultSpeechRate
        speakingId = equivId
        isSpeaking = true
        synthesizer.speak(utterance)
    }

    func stop() {
        synthesizer.stopSpeaking(at: .immediate)
        isSpeaking = false
        speakingId = nil
    }

    private func resolvedVoice(for langTag: String) -> AVSpeechSynthesisVoice? {
        if let voice = AVSpeechSynthesisVoice(language: langTag) { return voice }
        let lang = String(langTag.split(separator: "-").first ?? Substring(langTag))
        return AVSpeechSynthesisVoice(language: lang) ?? AVSpeechSynthesisVoice(language: "en-US")
    }

    // MARK: - AVSpeechSynthesizerDelegate

    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        DispatchQueue.main.async {
            self.isSpeaking = false
            self.speakingId = nil
        }
    }

    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        DispatchQueue.main.async {
            self.isSpeaking = false
            self.speakingId = nil
        }
    }
}
