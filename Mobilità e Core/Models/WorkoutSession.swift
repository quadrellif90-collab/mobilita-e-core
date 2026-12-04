//
//  WorkoutSession.swift
//  Mobilità e Core
//

import Foundation
import SwiftData

struct PainEntry: Codable, Identifiable, Hashable {
    var district: MuscleDistrict
    var level: Int

    var id: String { district.rawValue }
}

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
    /// Quanto è stato duro questo esercizio, da 1 a 10; nil se non segnato.
    var effort: Int?

    init(
        exerciseID: String,
        name: String,
        symbol: String,
        sets: Int,
        reps: Int,
        seconds: Int,
        setLogs: [SetLog] = [],
        effort: Int? = nil
    ) {
        self.exerciseID = exerciseID
        self.name = name
        self.symbol = symbol
        self.sets = sets
        self.reps = reps
        self.seconds = seconds
        self.setLogs = setLogs
        self.effort = effort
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

    /// La stima del massimo per una ripetizione con il carico migliore delle
    /// serie e le ripetizioni dell'esercizio: nil senza carico o in durata.
    var oneMaxText: String? {
        guard reps > 0, let weight = bestWeightKg, weight > 0 else { return nil }

        let estimation = PlateCalculator.oneMax(weight: weight, reps: reps)
        return "massimo stimato · \(PlateCalculator.oneMaxText(estimation))"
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
    var effort: Int = 0
    var focusDistrictRaw: String = ""
    var painData: Data = Data()
    var entriesData: Data = Data()
    /// Fastidio e registri già decodificati: evitano il JSON a ogni lettura.
    @Transient private var cachedPain: [PainEntry]?
    @Transient private var cachedEntries: [ExerciseLog]?

    init(
        uid: UUID = UUID(),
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
        note: String = "",
        effort: Int = 0,
        focusDistrict: MuscleDistrict? = nil,
        pain: [PainEntry] = []
    ) {
        self.uid = uid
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
        self.effort = min(10, max(0, effort))
        self.focusDistrictRaw = focusDistrict?.rawValue ?? ""
        self.painData = (try? JSONEncoder().encode(pain)) ?? Data()
        self.entriesData = (try? JSONEncoder().encode(entries)) ?? Data()
        self.cachedPain = pain
        self.cachedEntries = entries
    }

    var goal: TrainingGoal {
        TrainingGoal(rawValue: goalRaw) ?? .mobilita
    }

    var focusDistrict: MuscleDistrict? {
        MuscleDistrict(rawValue: focusDistrictRaw)
    }

    /// Vero quando c'è almeno una nota, una valutazione o un distretto scelto.
    var hasFeedback: Bool {
        effort > 0 || focusDistrict != nil || !note.isEmpty
    }

    var painEntries: [PainEntry] {
        get {
            if let cachedPain { return cachedPain }

            let decoded = (try? JSONDecoder().decode([PainEntry].self, from: painData)) ?? []
            cachedPain = decoded
            return decoded
        }
        set {
            painData = (try? JSONEncoder().encode(newValue)) ?? Data()
            cachedPain = newValue
        }
    }

    /// Vero quando la sessione ha almeno un distretto con fastidio.
    var hasPain: Bool {
        painEntries.contains { $0.level > 0 }
    }

    var entries: [ExerciseLog] {
        get {
            if let cachedEntries { return cachedEntries }

            let decoded = (try? JSONDecoder().decode([ExerciseLog].self, from: entriesData)) ?? []
            cachedEntries = decoded
            return decoded
        }
        set {
            entriesData = (try? JSONEncoder().encode(newValue)) ?? Data()
            cachedEntries = newValue
        }
    }
}
