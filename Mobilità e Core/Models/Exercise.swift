//
//  Exercise.swift
//  Mobilità e Core
//

import Foundation
import SwiftData

@Model
final class Exercise {
    var uid: String = ""
    var name: String = ""
    var districtRaw: String = MuscleDistrict.fullBody.rawValue
    var categoryRaw: String = ExerciseCategory.mobilita.rawValue
    var goalRaws: [String] = []
    var instructions: String = ""
    var symbol: String = "figure.flexibility"
    var modeRaw: String = ExerciseMode.durata.rawValue
    var defaultSeconds: Int = 40
    var defaultReps: Int = 10
    var defaultRest: Int = 20
    var isCustom: Bool = false
    var createdAt: Date = Date()
    @Attribute(.externalStorage) var gifData: Data?

    init(
        uid: String,
        name: String,
        district: MuscleDistrict,
        category: ExerciseCategory,
        goals: [TrainingGoal],
        instructions: String,
        symbol: String,
        mode: ExerciseMode,
        seconds: Int,
        reps: Int,
        rest: Int,
        isCustom: Bool = false,
        gifData: Data? = nil
    ) {
        self.uid = uid
        self.name = name
        self.districtRaw = district.rawValue
        self.categoryRaw = category.rawValue
        self.goalRaws = goals.map(\.rawValue)
        self.instructions = instructions
        self.symbol = symbol
        self.modeRaw = mode.rawValue
        self.defaultSeconds = seconds
        self.defaultReps = reps
        self.defaultRest = rest
        self.isCustom = isCustom
        self.createdAt = Date()
        self.gifData = gifData
    }

    var district: MuscleDistrict {
        get { MuscleDistrict(rawValue: districtRaw) ?? .fullBody }
        set { districtRaw = newValue.rawValue }
    }

    var category: ExerciseCategory {
        get { ExerciseCategory(rawValue: categoryRaw) ?? .mobilita }
        set { categoryRaw = newValue.rawValue }
    }

    var mode: ExerciseMode {
        get { ExerciseMode(rawValue: modeRaw) ?? .durata }
        set { modeRaw = newValue.rawValue }
    }

    var goals: [TrainingGoal] {
        goalRaws.compactMap { TrainingGoal(rawValue: $0) }
    }

    var targetText: String {
        mode == .reps ? "\(defaultReps) rip" : "\(defaultSeconds) s"
    }

    var parameterText: String {
        "\(mode.title) · \(targetText) · recupero \(defaultRest) s"
    }

    var subtitleText: String {
        "\(district.title) · \(category.title)"
    }
}
