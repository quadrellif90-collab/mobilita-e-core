//
//  LibraryImporter.swift
//  Mobilità e Core
//

import Foundation
import SwiftData

enum LibraryImporter {
    /// Cosa è andato storto l'ultima volta che la libreria è stata caricata.
    private(set) static var lastProblem: String?

    /// Carica libreria e schede predefinite solo al primo avvio.
    static func bootstrap(context: ModelContext) {
        reload(context: context)
    }

    /// Ricarica libreria, schede, pacchetti e tecnica e riporta quante voci ci sono.
    @discardableResult
    static func reload(context: ModelContext) -> (exercises: Int, workouts: Int) {
        lastProblem = nil
        seedExercisesIfNeeded(context: context)
        seedPresetsIfNeeded(context: context)
        seedSportPackagesIfNeeded(context: context)
        TechniqueImporter.apply(context: context)
        MovementImporter.apply(context: context)

        let exercises = (try? context.fetchCount(FetchDescriptor<Exercise>())) ?? 0
        let workouts = (try? context.fetchCount(FetchDescriptor<Workout>())) ?? 0

        if exercises == 0 {
            lastProblem = "La libreria non si è caricata: il file ExerciseLibrary.json non è leggibile dentro l'app."
        }

        return (exercises, workouts)
    }

    // MARK: - Esercizi

    private struct LibraryFile: Decodable {
        let exercises: [Item]
    }

    private struct Item: Decodable {
        let id: String
        let name: String
        let district: String
        let category: String
        let goals: [String]
        let symbol: String
        let mode: String
        let seconds: Int
        let reps: Int
        let rest: Int
        let instructions: String
        let movements: [String]?
    }

    static func libraryExercises() -> [Exercise] {
        guard
            let url = Bundle.main.url(forResource: "ExerciseLibrary", withExtension: "json"),
            let data = try? Data(contentsOf: url),
            let file = try? JSONDecoder().decode(LibraryFile.self, from: data)
        else {
            lastProblem = "ExerciseLibrary.json non trovato o non leggibile dentro l'app."
            return []
        }

        return file.exercises.map { item in
            Exercise(
                uid: item.id,
                name: item.name,
                district: MuscleDistrict(rawValue: item.district) ?? .fullBody,
                category: ExerciseCategory(rawValue: item.category) ?? .mobilita,
                goals: item.goals.compactMap { TrainingGoal(rawValue: $0) },
                instructions: item.instructions,
                symbol: item.symbol,
                mode: ExerciseMode(rawValue: item.mode) ?? .durata,
                seconds: item.seconds,
                reps: item.reps,
                rest: item.rest,
                movements: (item.movements ?? []).compactMap { MovementType(rawValue: $0) }
            )
        }
    }

    static func seedExercisesIfNeeded(context: ModelContext) {
        let count = (try? context.fetchCount(FetchDescriptor<Exercise>())) ?? 0
        guard count == 0 else { return }

        let items = libraryExercises()
        guard !items.isEmpty else { return }

        for item in items {
            context.insert(item)
        }
        try? context.save()
    }

    // MARK: - Schede predefinite

    static func seedPresetsIfNeeded(context: ModelContext) {
        let count = (try? context.fetchCount(FetchDescriptor<Workout>())) ?? 0
        guard count == 0 else { return }

        let exercises = (try? context.fetch(FetchDescriptor<Exercise>())) ?? []
        guard !exercises.isEmpty else { return }

        for workout in PresetWorkouts.makeWorkouts(from: exercises) {
            context.insert(workout)
        }
        try? context.save()
    }

    // MARK: - Pacchetti per sport

    /// Lo aggiunge anche alle installazioni già avviate: ogni sport che non ha
    /// ancora il suo pacchetto lo riceve ora, come ciclismo, snowboard e canottaggio.
    static func seedSportPackagesIfNeeded(context: ModelContext) {
        let workouts = (try? context.fetch(FetchDescriptor<Workout>())) ?? []
        let existing = Set(workouts.compactMap(\.sport))

        let missing = Sport.allCases.filter { !existing.contains($0) }
        guard !missing.isEmpty else { return }

        let exercises = (try? context.fetch(FetchDescriptor<Exercise>())) ?? []
        guard !exercises.isEmpty else { return }

        for workout in SportWorkouts.makeWorkouts(from: exercises) {
            guard let sport = workout.sport, missing.contains(sport) else { continue }
            context.insert(workout)
        }
        try? context.save()
    }

    // MARK: - Copie arrivate da iCloud

    /// Lo stesso esercizio o la stessa scheda possono arrivare da più dispositivi:
    /// si tiene la copia più recente e si eliminano le altre.
    static func deduplicate(context: ModelContext) {
        if let exercises = try? context.fetch(FetchDescriptor<Exercise>()) {
            var keepers: [String: Exercise] = [:]
            for exercise in exercises {
                guard let keeper = keepers[exercise.uid] else {
                    keepers[exercise.uid] = exercise
                    continue
                }
                if exercise.createdAt > keeper.createdAt {
                    context.delete(keeper)
                    keepers[exercise.uid] = exercise
                } else {
                    context.delete(exercise)
                }
            }
        }

        if let workouts = try? context.fetch(FetchDescriptor<Workout>()) {
            var presets: [String: Workout] = [:]
            for workout in workouts where workout.isPreset {
                guard let keeper = presets[workout.title] else {
                    presets[workout.title] = workout
                    continue
                }
                if workout.updatedAt > keeper.updatedAt {
                    context.delete(keeper)
                    presets[workout.title] = workout
                } else {
                    context.delete(workout)
                }
            }
        }

        if context.hasChanges {
            try? context.save()
        }
    }
}
