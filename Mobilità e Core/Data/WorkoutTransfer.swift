//
//  WorkoutTransfer.swift
//  Mobilità e Core
//

import Foundation

/// Porta una scheda fuori dall'app come file leggibile e la rilegge su un altro dispositivo.
enum WorkoutTransfer {
    static let formatIdentifier = "mobilita-e-core.scheda"
    static let currentVersion = 1

    // MARK: - File

    struct Document: Codable {
        var format: String
        var version: Int
        var app: String
        var exportedAt: Date
        var workout: Payload

        enum CodingKeys: String, CodingKey {
            case format = "formato"
            case version = "versione"
            case app
            case exportedAt = "esportataIl"
            case workout = "scheda"
        }
    }

    struct Payload: Codable {
        var title: String
        var subtitle: String
        var focus: String
        var goal: String
        var sport: String?
        var circuit: Bool?
        var rounds: Int?
        var roundRest: Int?
        var blocks: [BlockPayload]

        enum CodingKeys: String, CodingKey {
            case title = "titolo"
            case subtitle = "descrizione"
            case focus
            case goal = "obiettivo"
            case sport
            case circuit = "circuito"
            case rounds = "giri"
            case roundRest = "recuperoGiri"
            case blocks = "esercizi"
        }
    }

    struct BlockPayload: Codable {
        var exerciseID: String
        var name: String
        var symbol: String
        var phase: String
        var district: String
        var mode: String
        var sets: Int
        var reps: Int
        var seconds: Int
        var rest: Int
        var equipment: String
        var weightKg: Double
        var notes: String

        enum CodingKeys: String, CodingKey {
            case exerciseID = "idEsercizio"
            case name = "nome"
            case symbol = "icona"
            case phase = "fase"
            case district = "distretto"
            case mode = "modalita"
            case sets = "serie"
            case reps = "ripetizioni"
            case seconds = "secondi"
            case rest = "recupero"
            case equipment = "attrezzo"
            case weightKg = "pesoKg"
            case notes = "note"
        }

        init(block: BlockPlan) {
            exerciseID = block.exerciseID
            name = block.name
            symbol = block.symbol
            phase = block.phase.rawValue
            district = block.district.rawValue
            mode = block.mode.rawValue
            sets = block.sets
            reps = block.reps
            seconds = block.workSeconds
            rest = block.restSeconds
            equipment = block.equipment.rawValue
            weightKg = block.weightKg
            notes = block.notes
        }
    }

    struct Result {
        let title: String
        let subtitle: String
        let focus: String
        let goal: TrainingGoal
        let sport: Sport?
        let isCircuit: Bool
        let rounds: Int
        let roundRest: Int
        let blocks: [BlockPlan]
        let skippedNames: [String]
        let totalBlocks: Int

        var importedCount: Int { blocks.count }
        var skippedCount: Int { skippedNames.count }
    }

    enum TransferError: LocalizedError {
        case notASchedule
        case empty

        var errorDescription: String? {
            switch self {
            case .notASchedule:
                return "Il file scelto non è una scheda di Mobilità e Core."
            case .empty:
                return "La scheda non ha esercizi presenti in questa libreria, quindi non c'è nulla da importare."
            }
        }
    }

    // MARK: - Esportazione

    static func writeFile(for workout: Workout) -> URL? {
        let payload = Payload(
            title: workout.title,
            subtitle: workout.subtitle,
            focus: workout.focus,
            goal: workout.goal.rawValue,
            sport: workout.sport?.rawValue,
            circuit: workout.isCircuit,
            rounds: workout.rounds,
            roundRest: workout.roundRestSeconds,
            blocks: workout.blocks.map { BlockPayload(block: $0) }
        )

        let document = Document(
            format: formatIdentifier,
            version: currentVersion,
            app: "Mobilità e Core",
            exportedAt: Date(),
            workout: payload
        )

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        encoder.dateEncodingStrategy = .iso8601

        guard let data = try? encoder.encode(document) else { return nil }

        let url = FileManager.default.temporaryDirectory.appendingPathComponent(fileName(for: workout.title))
        do {
            try data.write(to: url, options: .atomic)
            return url
        } catch {
            return nil
        }
    }

    static func fileName(for title: String) -> String {
        let parts = title
            .components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { !$0.isEmpty }
        let base = parts.isEmpty ? "Scheda" : parts.joined(separator: "-")
        return "Scheda-\(base).json"
    }

    // MARK: - Importazione

    static func parse(data: Data, exercises: [Exercise]) throws -> Result {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601

        guard let document = try? decoder.decode(Document.self, from: data) else {
            throw TransferError.notASchedule
        }
        guard document.format == formatIdentifier else {
            throw TransferError.notASchedule
        }

        var library: [String: Exercise] = [:]
        for exercise in exercises {
            library[exercise.uid] = exercise
        }

        var blocks: [BlockPlan] = []
        var skipped: [String] = []

        for payload in document.workout.blocks {
            guard let exercise = library[payload.exerciseID] else {
                if !skipped.contains(payload.name) {
                    skipped.append(payload.name)
                }
                continue
            }

            blocks.append(
                BlockPlan(
                    phase: Phase(rawValue: payload.phase) ?? .lavoro,
                    exerciseID: exercise.uid,
                    name: exercise.name,
                    symbol: exercise.symbol,
                    district: exercise.district,
                    mode: ExerciseMode(rawValue: payload.mode) ?? exercise.mode,
                    sets: max(1, payload.sets),
                    reps: max(1, payload.reps),
                    workSeconds: max(5, payload.seconds),
                    restSeconds: max(0, payload.rest),
                    equipment: Equipment(rawValue: payload.equipment) ?? .corpoLibero,
                    weightKg: max(0, payload.weightKg),
                    notes: payload.notes
                )
            )
        }

        guard !blocks.isEmpty else {
            throw TransferError.empty
        }

        let title = document.workout.title.trimmingCharacters(in: .whitespacesAndNewlines)

        return Result(
            title: title.isEmpty ? "Scheda importata" : title,
            subtitle: document.workout.subtitle,
            focus: document.workout.focus,
            goal: TrainingGoal(rawValue: document.workout.goal) ?? .mobilita,
            sport: document.workout.sport.flatMap { Sport(rawValue: $0) },
            isCircuit: document.workout.circuit ?? false,
            rounds: min(6, max(2, document.workout.rounds ?? 3)),
            roundRest: min(180, max(0, document.workout.roundRest ?? 60)),
            blocks: blocks,
            skippedNames: skipped,
            totalBlocks: max(document.workout.blocks.count, blocks.count + skipped.count)
        )
    }
}
