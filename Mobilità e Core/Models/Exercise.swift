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
    var equipmentRaw: String = Equipment.corpoLibero.rawValue
    var goalRaws: [String] = []
    var instructions: String = ""
    var symbol: String = "figure.flexibility"
    var modeRaw: String = ExerciseMode.durata.rawValue
    var defaultSeconds: Int = 40
    var defaultReps: Int = 10
    var defaultRest: Int = 20
    var isCustom: Bool = false
    var isFavorite: Bool = false
    var createdAt: Date = Date()
    var youtubeURLString: String = ""
    /// I passi della tecnica, uno per riga.
    var technique: String = ""
    /// Gli errori comuni, uno per riga.
    var mistakes: String = ""
    /// Come respirare durante l'esecuzione.
    var breathing: String = ""
    /// La versione più facile, quando serve.
    var easierText: String = ""
    /// La versione più difficile, quando è il momento.
    var harderText: String = ""
    @Attribute(.externalStorage) var gifData: Data?
    @Attribute(.externalStorage) var videoData: Data?
    /// I tipi di movimento dell'esercizio (trazione, spinta, rotazione…).
    var movementRaws: [String] = []

    init(
        uid: String,
        name: String,
        district: MuscleDistrict,
        category: ExerciseCategory,
        equipment: Equipment = .corpoLibero,
        goals: [TrainingGoal],
        instructions: String,
        symbol: String,
        mode: ExerciseMode,
        seconds: Int,
        reps: Int,
        rest: Int,
        isCustom: Bool = false,
        isFavorite: Bool = false,
        gifData: Data? = nil,
        videoData: Data? = nil,
        youtubeURL: String = "",
        technique: String = "",
        mistakes: String = "",
        breathing: String = "",
        easierText: String = "",
        harderText: String = "",
        movements: [MovementType] = []
    ) {
        self.uid = uid
        self.name = name
        self.districtRaw = district.rawValue
        self.categoryRaw = category.rawValue
        self.equipmentRaw = equipment.rawValue
        self.goalRaws = goals.map(\.rawValue)
        self.instructions = instructions
        self.symbol = symbol
        self.modeRaw = mode.rawValue
        self.defaultSeconds = seconds
        self.defaultReps = reps
        self.defaultRest = rest
        self.isCustom = isCustom
        self.isFavorite = isFavorite
        self.createdAt = Date()
        self.gifData = gifData
        self.videoData = videoData
        self.youtubeURLString = youtubeURL
        self.technique = technique
        self.mistakes = mistakes
        self.breathing = breathing
        self.easierText = easierText
        self.harderText = harderText
        self.movementRaws = movements.map(\.rawValue)
    }

    var movements: Set<MovementType> {
        Set(movementRaws.compactMap { MovementType(rawValue: $0) })
    }

    var district: MuscleDistrict {
        get { MuscleDistrict(rawValue: districtRaw) ?? .fullBody }
        set { districtRaw = newValue.rawValue }
    }

    var category: ExerciseCategory {
        get { ExerciseCategory(rawValue: categoryRaw) ?? .mobilita }
        set { categoryRaw = newValue.rawValue }
    }

    var equipment: Equipment {
        get { Equipment(rawValue: equipmentRaw) ?? .corpoLibero }
        set { equipmentRaw = newValue.rawValue }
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

    /// Identificativo del video di YouTube, ricavato dal link.
    var youtubeID: String? {
        YouTubeLink.videoID(from: youtubeURLString)
    }

    var hasYouTube: Bool {
        youtubeID != nil
    }
}
