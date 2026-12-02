//
//  SessionCheckpoint.swift
//  Mobilità e Core
//
//  La sessione interrotta: passo raggiunto, statistiche e tempo già fatto.
//

import Foundation

/// Il punto di ripresa di una sessione: la scheda com'era, il passo a cui si
/// era arrivati, le statistiche già raccolte e il tempo fatto finora.
struct SessionCheckpoint: Codable, Identifiable {
    var workoutID: UUID
    var title: String
    var goalRaw: String
    var circuitRounds: Int
    var circuitRest: Int
    var isDeload: Bool
    var blocks: [BlockPlan]
    var stepIndex: Int
    var elapsedSeconds: Int
    var stats: SessionStats
    var savedAt: Date

    var id: String {
        "\(workoutID.uuidString)-\(savedAt.timeIntervalSince1970)"
    }

    var goal: TrainingGoal {
        TrainingGoal(rawValue: goalRaw) ?? .mobilita
    }
}

/// Dove sta il punto di ripresa: nelle preferenze del telefono, per un giorno.
enum SessionCheckpointStore {
    static let key = "sessionCheckpoint"
    /// Dopo un giorno il punto di ripresa non ha più senso.
    static let maxAge: TimeInterval = 24 * 60 * 60

    static func save(_ checkpoint: SessionCheckpoint) {
        guard let data = try? JSONEncoder().encode(checkpoint) else { return }
        UserDefaults.standard.set(data, forKey: key)
    }

    static func load() -> SessionCheckpoint? {
        guard
            let data = UserDefaults.standard.data(forKey: key),
            let checkpoint = try? JSONDecoder().decode(SessionCheckpoint.self, from: data)
        else { return nil }

        guard Date().timeIntervalSince(checkpoint.savedAt) < maxAge else {
            clear()
            return nil
        }

        return checkpoint
    }

    static func clear() {
        UserDefaults.standard.removeObject(forKey: key)
    }
}
