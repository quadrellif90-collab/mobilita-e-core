//
//  Feedback.swift
//  Mobilità e Core
//

import AudioToolbox
import UIKit

/// Suoni di sistema e vibrazioni del player.
enum Feedback {
    static func tick(sound: Bool) {
        guard sound else { return }
        AudioServicesPlaySystemSound(1104)
    }

    static func go(sound: Bool) {
        guard sound else { return }
        AudioServicesPlaySystemSound(1057)
    }

    static func rest(sound: Bool) {
        guard sound else { return }
        AudioServicesPlaySystemSound(1016)
    }

    static func finish(sound: Bool) {
        guard sound else { return }
        AudioServicesPlaySystemSound(1025)
    }

    static func impact(_ style: UIImpactFeedbackGenerator.FeedbackStyle) {
        let generator = UIImpactFeedbackGenerator(style: style)
        generator.prepare()
        generator.impactOccurred()
    }

    static func success() {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }
}
