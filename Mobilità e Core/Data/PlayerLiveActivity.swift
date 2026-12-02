//
//  PlayerLiveActivity.swift
//  Mobilità e Core
//
//  Sessione in corso nella schermata di blocco e nella Dynamic Island.
//

import ActivityKit
import Foundation

/// Quello che l'attività mostra: esercizio, fase, serie e tempo che scorre.
///
/// La stessa struttura esiste anche nell'estensione widget
/// (`Scheda di oggi/PlayerActivity.swift`): sono due processi diversi e si
/// scambiano i dati serializzati, quindi i campi devono restare identici.
struct PlayerActivityAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var workoutTitle: String
        var title: String
        var phaseLabel: String
        var setLabel: String
        var nextName: String
        var isPaused: Bool
        var isDeload: Bool
        /// Vero quando la fase ha un tempo che scorre (conto alla rovescia).
        var countsDown: Bool
        var phaseStart: Date
        var phaseEnd: Date
        var remaining: Int
        var elapsed: Int
    }

    var startedAt: Date
}

/// Avvia, aggiorna e chiude l'attività della sessione.
@MainActor
enum PlayerLiveActivity {
    private static var current: Activity<PlayerActivityAttributes>?

    /// Vero se l'utente ha lasciato attive le attività in corso.
    static var isAvailable: Bool {
        ActivityAuthorizationInfo().areActivitiesEnabled
    }

    static func start(state: PlayerActivityAttributes.ContentState, startedAt: Date) {
        guard isAvailable else { return }
        end()

        do {
            current = try Activity.request(
                attributes: PlayerActivityAttributes(startedAt: startedAt),
                content: ActivityContent(state: state, staleDate: nil),
                pushType: nil
            )
        } catch {
            current = nil
        }
    }

    static func update(_ state: PlayerActivityAttributes.ContentState) {
        guard let activity = current else { return }

        Task {
            await activity.update(ActivityContent(state: state, staleDate: nil))
        }
    }

    static func end() {
        guard let activity = current else { return }
        current = nil

        Task {
            await activity.end(nil, dismissalPolicy: .immediate)
        }
    }
}
