//
//  Workout.swift
//  Mobilità e Core
//

import Foundation
import SwiftData

@Model
final class Workout {
    var uid: UUID = UUID()
    var title: String = ""
    var subtitle: String = ""
    var focus: String = ""
    var goalRaw: String = TrainingGoal.mobilita.rawValue
    var sportRaw: String = ""
    var isCircuit: Bool = false
    var rounds: Int = 3
    var roundRestSeconds: Int = 60
    var isPreset: Bool = false
    var isFavorite: Bool = false
    var createdAt: Date = Date()
    var updatedAt: Date = Date()
    var blocksData: Data = Data()
    /// I blocchi già decodificati: evita di rifare il JSON a ogni lettura.
    @Transient private var cachedBlocks: [BlockPlan]?

    init(
        uid: UUID = UUID(),
        title: String,
        subtitle: String,
        focus: String,
        goal: TrainingGoal,
        isPreset: Bool,
        isFavorite: Bool = false,
        blocks: [BlockPlan],
        sport: Sport? = nil,
        isCircuit: Bool = false,
        rounds: Int = 3,
        roundRestSeconds: Int = 60
    ) {
        self.uid = uid
        self.title = title
        self.subtitle = subtitle
        self.focus = focus
        self.goalRaw = goal.rawValue
        self.sportRaw = sport?.rawValue ?? ""
        self.isCircuit = isCircuit
        self.rounds = min(6, max(2, rounds))
        self.roundRestSeconds = min(180, max(0, roundRestSeconds))
        self.isPreset = isPreset
        self.isFavorite = isFavorite
        self.createdAt = Date()
        self.updatedAt = Date()
        self.blocksData = (try? JSONEncoder().encode(blocks)) ?? Data()
        self.cachedBlocks = blocks
    }

    var goal: TrainingGoal {
        TrainingGoal(rawValue: goalRaw) ?? .mobilita
    }

    var sport: Sport? {
        Sport(rawValue: sportRaw)
    }

    var blocks: [BlockPlan] {
        get {
            if let cachedBlocks { return cachedBlocks }

            let decoded = (try? JSONDecoder().decode([BlockPlan].self, from: blocksData)) ?? []
            cachedBlocks = decoded
            return decoded
        }
        set {
            blocksData = (try? JSONEncoder().encode(newValue)) ?? Data()
            cachedBlocks = newValue
        }
    }

    var exerciseCount: Int { blocks.count }

    var setCount: Int { blocks.reduce(0) { $0 + $1.sets } }

    var activePhases: [Phase] {
        Phase.allCases.filter { phase in blocks.contains { $0.phase == phase } }
    }

    var estimatedSeconds: Int {
        if isCircuit {
            let work = blocks.reduce(0) { total, block in
                let seconds = block.mode == .reps ? max(15, block.reps * 3) : max(10, block.workSeconds)
                return total + 5 + seconds
            }
            return rounds * work + max(0, rounds - 1) * roundRestSeconds
        }

        return blocks.reduce(0) { $0 + 5 + $1.estimatedSeconds }
    }

    var estimatedMinutes: Int {
        max(5, Int((Double(estimatedSeconds) / 60.0).rounded()))
    }

    /// "Circuito · 3 giri" quando la scheda si esegue a circuito.
    var circuitText: String? {
        guard isCircuit else { return nil }
        return "Circuito · \(rounds) giri"
    }
}
