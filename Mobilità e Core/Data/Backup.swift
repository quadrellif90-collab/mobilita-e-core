//
//  Backup.swift
//  Mobilità e Core
//

import Foundation
import SwiftData

struct BackupExercise: Codable {
    var uid: String
    var name: String
    var district: String
    var category: String
    var equipment: String?
    var goals: [String]
    var instructions: String
    var symbol: String
    var mode: String
    var seconds: Int
    var reps: Int
    var rest: Int
    var isCustom: Bool
    var isFavorite: Bool?
    var gif: Data?
    var video: Data?
    var youtube: String?

    enum CodingKeys: String, CodingKey {
        case uid
        case name = "nome"
        case district = "distretto"
        case category = "categoria"
        case equipment = "attrezzo"
        case goals = "obiettivi"
        case instructions = "istruzioni"
        case symbol = "icona"
        case mode = "modalita"
        case seconds = "secondi"
        case reps = "ripetizioni"
        case rest = "recupero"
        case isCustom = "personalizzato"
        case isFavorite = "preferito"
        case gif
        case video
        case youtube
    }

    init(exercise: Exercise) {
        uid = exercise.uid
        name = exercise.name
        district = exercise.districtRaw
        category = exercise.categoryRaw
        equipment = exercise.equipmentRaw
        goals = exercise.goalRaws
        instructions = exercise.instructions
        symbol = exercise.symbol
        mode = exercise.modeRaw
        seconds = exercise.defaultSeconds
        reps = exercise.defaultReps
        rest = exercise.defaultRest
        isCustom = exercise.isCustom
        isFavorite = exercise.isFavorite
        gif = exercise.gifData
        video = exercise.videoData
        youtube = exercise.youtubeURLString
    }

    func makeExercise() -> Exercise {
        Exercise(
            uid: uid,
            name: name,
            district: MuscleDistrict(rawValue: district) ?? .fullBody,
            category: ExerciseCategory(rawValue: category) ?? .mobilita,
            equipment: Equipment(rawValue: equipment ?? "") ?? .corpoLibero,
            goals: goals.compactMap { TrainingGoal(rawValue: $0) },
            instructions: instructions,
            symbol: symbol,
            mode: ExerciseMode(rawValue: mode) ?? .durata,
            seconds: max(5, seconds),
            reps: max(1, reps),
            rest: max(0, rest),
            isCustom: isCustom,
            isFavorite: isFavorite ?? false,
            gifData: gif,
            videoData: video,
            youtubeURL: youtube ?? ""
        )
    }
}

struct BackupWorkout: Codable {
    var uid: UUID
    var title: String
    var subtitle: String
    var focus: String
    var goal: String
    var sport: String?
    var isPreset: Bool
    var isCircuit: Bool
    var rounds: Int
    var roundRest: Int
    var blocks: [WorkoutTransfer.BlockPayload]

    enum CodingKeys: String, CodingKey {
        case uid
        case title = "titolo"
        case subtitle = "descrizione"
        case focus
        case goal = "obiettivo"
        case sport
        case isPreset = "predefinita"
        case isCircuit = "circuito"
        case rounds = "giri"
        case roundRest = "recuperoGiri"
        case blocks = "esercizi"
    }

    init(workout: Workout) {
        uid = workout.uid
        title = workout.title
        subtitle = workout.subtitle
        focus = workout.focus
        goal = workout.goalRaw
        sport = workout.sportRaw.isEmpty ? nil : workout.sportRaw
        isPreset = workout.isPreset
        isCircuit = workout.isCircuit
        rounds = workout.rounds
        roundRest = workout.roundRestSeconds
        blocks = workout.blocks.map { WorkoutTransfer.BlockPayload(block: $0) }
    }

    func makeWorkout() -> Workout {
        Workout(
            uid: uid,
            title: title,
            subtitle: subtitle,
            focus: focus,
            goal: TrainingGoal(rawValue: goal) ?? .mobilita,
            isPreset: isPreset,
            blocks: blocks.compactMap { payload in
                BlockPlan(
                    phase: Phase(rawValue: payload.phase) ?? .lavoro,
                    exerciseID: payload.exerciseID,
                    name: payload.name,
                    symbol: payload.symbol,
                    district: MuscleDistrict(rawValue: payload.district) ?? .fullBody,
                    mode: ExerciseMode(rawValue: payload.mode) ?? .durata,
                    sets: max(1, payload.sets),
                    reps: max(1, payload.reps),
                    workSeconds: max(5, payload.seconds),
                    restSeconds: max(0, payload.rest),
                    equipment: Equipment(rawValue: payload.equipment) ?? .corpoLibero,
                    weightKg: max(0, payload.weightKg),
                    notes: payload.notes
                )
            },
            sport: sport.flatMap { Sport(rawValue: $0) },
            isCircuit: isCircuit,
            rounds: rounds,
            roundRestSeconds: roundRest
        )
    }
}

struct BackupSession: Codable {
    var uid: UUID
    var workoutID: UUID
    var workoutTitle: String
    var goal: String
    var startedAt: Date
    var endedAt: Date
    var durationSeconds: Int
    var completedSets: Int
    var completedReps: Int
    var skippedSteps: Int
    var note: String
    var effort: Int
    var focusDistrict: String
    var pain: [PainEntry]
    var entries: [ExerciseLog]

    enum CodingKeys: String, CodingKey {
        case uid
        case workoutID = "idScheda"
        case workoutTitle = "scheda"
        case goal = "obiettivo"
        case startedAt = "inizio"
        case endedAt = "fine"
        case durationSeconds = "durataSecondi"
        case completedSets = "serie"
        case completedReps = "ripetizioni"
        case skippedSteps = "passaggiSaltati"
        case note
        case effort = "sforzo"
        case focusDistrict = "distretto"
        case pain = "fastidio"
        case entries = "esercizi"
    }

    init(session: WorkoutSession) {
        uid = session.uid
        workoutID = session.workoutID
        workoutTitle = session.workoutTitle
        goal = session.goalRaw
        startedAt = session.startedAt
        endedAt = session.endedAt
        durationSeconds = session.durationSeconds
        completedSets = session.completedSets
        completedReps = session.completedReps
        skippedSteps = session.skippedSteps
        note = session.note
        effort = session.effort
        focusDistrict = session.focusDistrictRaw
        pain = session.painEntries
        entries = session.entries
    }

    func makeSession() -> WorkoutSession {
        WorkoutSession(
            uid: uid,
            workoutID: workoutID,
            workoutTitle: workoutTitle,
            goal: TrainingGoal(rawValue: goal) ?? .mobilita,
            startedAt: startedAt,
            endedAt: endedAt,
            durationSeconds: max(0, durationSeconds),
            completedSets: max(0, completedSets),
            completedReps: max(0, completedReps),
            skippedSteps: max(0, skippedSteps),
            entries: entries,
            note: note,
            effort: effort,
            focusDistrict: focusDistrict.isEmpty ? nil : MuscleDistrict(rawValue: focusDistrict),
            pain: pain
        )
    }
}

struct BackupFile: Codable {
    var format: String
    var version: Int
    var app: String
    var exportedAt: Date
    var exercises: [BackupExercise]
    var workouts: [BackupWorkout]
    var sessions: [BackupSession]

    enum CodingKeys: String, CodingKey {
        case format = "formato"
        case version = "versione"
        case app
        case exportedAt = "esportatoIl"
        case exercises = "esercizi"
        case workouts = "schede"
        case sessions = "sessioni"
    }
}

enum Backup {
    static let formatIdentifier = "mobilita-e-core.backup"
    static let currentVersion = 1

    enum RestoreMode: String, CaseIterable, Identifiable {
        case merge, replace

        var id: String { rawValue }

        var title: String {
            switch self {
            case .merge: return "Aggiungi ai dati esistenti"
            case .replace: return "Sostituisci tutto"
            }
        }
    }

    enum BackupError: LocalizedError {
        case notABackup

        var errorDescription: String? {
            "Il file scelto non è un backup di Mobilità e Core."
        }
    }

    // MARK: - Esportazione

    static func makeFile(
        exercises: [Exercise],
        workouts: [Workout],
        sessions: [WorkoutSession]
    ) -> BackupFile {
        BackupFile(
            format: formatIdentifier,
            version: currentVersion,
            app: "Mobilità e Core",
            exportedAt: Date(),
            exercises: exercises.map { BackupExercise(exercise: $0) },
            workouts: workouts.map { BackupWorkout(workout: $0) },
            sessions: sessions.map { BackupSession(session: $0) }
        )
    }

    static func write(_ backup: BackupFile) -> URL? {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601

        guard let data = try? encoder.encode(backup) else { return nil }

        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        let name = "MobilitaECore-Backup-\(formatter.string(from: Date())).json"
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(name)

        do {
            try data.write(to: url, options: .atomic)
            return url
        } catch {
            return nil
        }
    }

    static func parse(_ data: Data) throws -> BackupFile {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601

        guard
            let file = try? decoder.decode(BackupFile.self, from: data),
            file.format == formatIdentifier
        else {
            throw BackupError.notABackup
        }

        return file
    }

    // MARK: - Ripristino

    struct Outcome {
        let added: Int
        let skipped: Int
        let removed: Int
    }

    static func restore(_ file: BackupFile, mode: RestoreMode, context: ModelContext) -> Outcome {
        var removed = 0

        if mode == .replace {
            let exercises = (try? context.fetch(FetchDescriptor<Exercise>())) ?? []
            let workouts = (try? context.fetch(FetchDescriptor<Workout>())) ?? []
            let sessions = (try? context.fetch(FetchDescriptor<WorkoutSession>())) ?? []

            removed = exercises.count + workouts.count + sessions.count

            for exercise in exercises { context.delete(exercise) }
            for workout in workouts { context.delete(workout) }
            for session in sessions { context.delete(session) }

            try? context.save()
        }

        let exerciseIDs = Set(((try? context.fetch(FetchDescriptor<Exercise>())) ?? []).map(\.uid))
        let workoutIDs = Set(((try? context.fetch(FetchDescriptor<Workout>())) ?? []).map(\.uid))
        let sessionIDs = Set(((try? context.fetch(FetchDescriptor<WorkoutSession>())) ?? []).map(\.uid))

        var added = 0
        var skipped = 0

        for item in file.exercises {
            guard !exerciseIDs.contains(item.uid) else {
                skipped += 1
                continue
            }
            context.insert(item.makeExercise())
            added += 1
        }

        for item in file.workouts {
            guard !workoutIDs.contains(item.uid) else {
                skipped += 1
                continue
            }
            context.insert(item.makeWorkout())
            added += 1
        }

        for item in file.sessions {
            guard !sessionIDs.contains(item.uid) else {
                skipped += 1
                continue
            }
            context.insert(item.makeSession())
            added += 1
        }

        try? context.save()

        return Outcome(added: added, skipped: skipped, removed: removed)
    }
}
