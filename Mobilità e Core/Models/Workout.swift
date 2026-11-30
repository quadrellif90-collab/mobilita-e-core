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
    var isPreset: Bool = false
    var createdAt: Date = Date()
    var updatedAt: Date = Date()
    var blocksData: Data = Data()

    init(
        title: String,
        subtitle: String,
        focus: String,
        goal: TrainingGoal,
        isPreset: Bool,
        blocks: [BlockPlan],
        sport: Sport? = nil
    ) {
        self.uid = UUID()
        self.title = title
        self.subtitle = subtitle
        self.focus = focus
        self.goalRaw = goal.rawValue
        self.sportRaw = sport?.rawValue ?? ""
        self.isPreset = isPreset
        self.createdAt = Date()
        self.updatedAt = Date()
        self.blocksData = (try? JSONEncoder().encode(blocks)) ?? Data()
    }

    var goal: TrainingGoal {
        TrainingGoal(rawValue: goalRaw) ?? .mobilita
    }

    var sport: Sport? {
        Sport(rawValue: sportRaw)
    }

    var blocks: [BlockPlan] {
        get { (try? JSONDecoder().decode([BlockPlan].self, from: blocksData)) ?? [] }
        set { blocksData = (try? JSONEncoder().encode(newValue)) ?? Data() }
    }

    var exerciseCount: Int { blocks.count }

    var setCount: Int { blocks.reduce(0) { $0 + $1.sets } }

    var activePhases: [Phase] {
        Phase.allCases.filter { phase in blocks.contains { $0.phase == phase } }
    }

    var estimatedSeconds: Int {
        blocks.reduce(0) { $0 + 5 + $1.estimatedSeconds }
    }

    var estimatedMinutes: Int {
        max(5, Int((Double(estimatedSeconds) / 60.0).rounded()))
    }
}
