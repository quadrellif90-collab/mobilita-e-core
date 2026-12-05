//
//  BlockPlan.swift
//  Mobilità e Core
//

import Foundation

/// Una voce di scheda: un esercizio con le sue serie, il suo target e il recupero.
struct BlockPlan: Codable, Identifiable, Hashable {
    var id: UUID
    var phase: Phase
    var exerciseID: String
    var name: String
    var symbol: String
    var district: MuscleDistrict
    var mode: ExerciseMode
    var sets: Int
    var reps: Int
    var workSeconds: Int
    var restSeconds: Int
    var equipment: Equipment
    var weightKg: Double
    var notes: String

    init(
        phase: Phase,
        exerciseID: String,
        name: String,
        symbol: String,
        district: MuscleDistrict,
        mode: ExerciseMode,
        sets: Int,
        reps: Int,
        workSeconds: Int,
        restSeconds: Int,
        equipment: Equipment = .corpoLibero,
        weightKg: Double = 0,
        notes: String = ""
    ) {
        self.id = UUID()
        self.phase = phase
        self.exerciseID = exerciseID
        self.name = name
        self.symbol = symbol
        self.district = district
        self.mode = mode
        self.sets = sets
        self.reps = reps
        self.workSeconds = workSeconds
        self.restSeconds = restSeconds
        self.equipment = equipment
        self.weightKg = equipment.usesWeight ? weightKg : 0
        self.notes = notes
    }

    init(phase: Phase, exercise: Exercise, sets: Int, rest: Int, overrideSeconds: Int? = nil) {
        self.init(
            phase: phase,
            exerciseID: exercise.uid,
            name: exercise.name,
            symbol: exercise.symbol,
            district: exercise.district,
            mode: exercise.mode,
            sets: sets,
            reps: exercise.defaultReps,
            workSeconds: overrideSeconds ?? exercise.defaultSeconds,
            restSeconds: rest
        )
    }

    /// "3 serie · 40 s" oppure "3 serie · 12 rip"; include attrezzo e carico se impostati.
    var targetText: String {
        mode == .reps ? "\(sets) serie · \(reps) rip" : "\(sets) serie · \(workSeconds) s"
    }

    var restText: String {
        "recupero \(restSeconds) s"
    }

    var equipmentText: String {
        guard equipment != .corpoLibero else { return "" }
        return equipment.usesWeight && weightKg > 0
            ? "\(equipment.shortTitle) · \(BlockPlan.formattedWeight(weightKg)) kg"
            : equipment.shortTitle
    }

    var detailText: String {
        var parts = [targetText, restText]
        if let gear = equipmentText.isEmpty ? nil : equipmentText { parts.append(gear) }
        return parts.joined(separator: " · ")
    }

    /// "22,5" con la virgola italiana, come i punteggi del fastidio.
    static func formattedWeight(_ value: Double) -> String {
        if value.rounded() == value { return String(format: "%.0f", value) }
        return String(format: "%.1f", value).replacingOccurrences(of: ".", with: ",")
    }

    var estimatedSeconds: Int {
        let work = mode == .reps ? max(15, reps * 3) : max(10, workSeconds)
        return sets * work + sets * max(0, restSeconds)
    }
}
