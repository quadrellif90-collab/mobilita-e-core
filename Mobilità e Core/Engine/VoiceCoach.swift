//
//  VoiceCoach.swift
//  Mobilità e Core
//
//  La voce che guida la sessione, con la voce di sistema in italiano.
//

import AVFoundation

/// Parla durante la sessione: abbassa la musica invece di fermarla.
final class VoiceCoach {
    static let shared = VoiceCoach()

    private let synthesizer = AVSpeechSynthesizer()

    private init() { }

    /// Dice una frase, solo se la voce è accesa.
    func say(_ text: String, enabled: Bool) {
        guard enabled, !text.isEmpty else { return }

        if synthesizer.isSpeaking {
            synthesizer.stopSpeaking(at: .immediate)
        }

        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
        try? session.setActive(true)

        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = AVSpeechSynthesisVoice(language: "it-IT")
        utterance.rate = 0.5

        synthesizer.speak(utterance)
    }

    func stop() {
        synthesizer.stopSpeaking(at: .immediate)
    }
}
