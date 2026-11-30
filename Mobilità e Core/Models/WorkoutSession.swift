//
//  WorkoutSession.swift
//  Mobilità e Core
//

import Foundation
import SwiftData

struct SetLog: Codable, Hashable {
    var equipment: Equipment
    var weightKg: Double

    var label: String {
        guard equipment != .corpoLibero else { return equipment.shortTitle }
        return equipment.usesWeight && weightKg > 0
            ? "\(equipment.shortTitle) · \(BlockPlan.formattedWeight(weightKg)) kg"
            : equipment.shortTitle
    }
}

struct ExerciseLog: Codable, Identifiable, Hashable {
    var exerciseID: String
    var name: String
    var symbol: String
    var sets: Int
    var reps: Int
    var seconds: Int
    var setLogs: [SetLog]

    init(
        exerciseID: String,
        name: String,
        symbol: String,
        sets: Int,
        reps: Int,
        seconds: Int,
        setLogs: [SetLog] = []
    ) {
        self.exerciseID = exerciseID
        self.name = name
        self.symbol = symbol
        self.sets = sets
        self.reps = reps
        self.seconds = seconds
        self.setLogs = setLogs
    }

    var id: String { exerciseID }

    var detailText: String {
        var parts = ["\(sets) serie"]
        if reps > 0 { parts.append("\(reps) rip") }
        if seconds > 0 { parts.append("\(seconds) s") }
        return parts.joined(separator: " · ")
    }

    /// Attrezzi usati, uno per serie ripetuto; il carico migliore fra le serie.
    var equipmentSummary: String {
        let labels = Set(setLogs.map(\.label)).sorted()
        return labels.isEmpty ? "" : labels.joined(separator: ", ")
    }

    var bestWeightKg: Double? {
        setLogs.filter(\.equipment.usesWeight).map(\.weightKg).max()
    }

    var weightText: String? {
        guard let weight = bestWeightKg, weight > 0 else { return nil }
        return "\(BlockPlan.formattedWeight(weight)) kg"
    }

    var bestWeightSource: Equipment? {
        setLogs.first { $0.equipment.usesWeight && $0.weightKg == bestWeightKg }?.equipment
    }
}

@Model
final class WorkoutSession {
    var uid: UUID = UUID()
    var workoutID: UUID = UUID()
    var workoutTitle: String = ""
    var goalRaw: String = TrainingGoal.mobilita.rawValue
    var startedAt: Date = Date()
    var endedAt: Date = Date()
    var durationSeconds: Int = 0
    var completedSets: Int = 0
    var completedReps: Int = 0
    var skippedSteps: Int = 0
    var note: String = ""
    var entriesData: Data = Data()

    init(
        workoutID: UUID,
        workoutTitle: String,
        goal: TrainingGoal,
        startedAt: Date,
        endedAt: Date,
        durationSeconds: Int,
        completedSets: Int,
        completedReps: Int,
        skippedSteps: Int,
        entries: [ExerciseLog],
        note: String = ""
    ) {
        self.uid = UUID()
        self.workoutID = workoutID
        self.workoutTitle = workoutTitle
        self.goalRaw = goal.rawValue
        self.startedAt = startedAt
        self.endedAt = endedAt
        self.durationSeconds = durationSeconds
        self.completedSets = completedSets
        self.completedReps = completedReps
        self.skippedSteps = skippedSteps
        self.note = note
        self.entriesData = (try? JSONEncoder().encode(entries)) ?? Data()
    }

    var goal: TrainingGoal {
        TrainingGoal(rawValue: goalRaw) ?? .mobilita
    }

    var entries: [ExerciseLog] {
        (try? JSONDecoder().decode([ExerciseLog].self, from: entriesData)) ?? []
    }
}
