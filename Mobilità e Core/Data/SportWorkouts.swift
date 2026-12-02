//
//  SportWorkouts.swift
//  Mobilità e Core
//

import Foundation

/// Un pacchetto di allenamento per ogni sport: riscaldamento, lavoro,
/// defaticamento e stretching sui distretti più sollecitati.
enum SportWorkouts {

    private struct Load {
        let warmupSeconds: Int
        let workSets: Int
        let workRest: Int
    }

    static func makeWorkouts(from exercises: [Exercise]) -> [Workout] {
        guard !exercises.isEmpty else { return [] }
        return Sport.allCases.map { makeWorkout(for: $0, from: exercises) }
    }

    private static func makeWorkout(for sport: Sport, from exercises: [Exercise]) -> Workout {
        let load = load(for: sport)
        let mobility = exercises.filter { $0.category == .mobilita }
        let recovery = exercises.filter { $0.category == .recupero }
        let stretching = exercises.filter { $0.category == .stretching }
        let workPool = exercises.filter { exercise in
            [ExerciseCategory.prevenzione, .stabilita, .tonificazione, .core].contains(exercise.category)
        }

        var used: [Exercise] = []

        let warmup = choose(mobility, count: 3, districts: sport.districts, excluding: used)
        used.append(contentsOf: warmup)

        let work = choose(workPool, count: 6, districts: sport.districts, excluding: used)
        used.append(contentsOf: work)

        let cooldown = choose(recovery, count: 2, districts: sport.districts, excluding: used)
        used.append(contentsOf: cooldown)

        let stretch = choose(stretching, count: 3, districts: sport.districts, excluding: used)

        let blocks =
            warmup.map {
                BlockPlan(phase: .riscaldamento, exercise: $0, sets: 1, rest: 10, overrideSeconds: load.warmupSeconds)
            }
            + work.map {
                BlockPlan(phase: .lavoro, exercise: $0, sets: load.workSets, rest: load.workRest)
            }
            + cooldown.map {
                BlockPlan(phase: .defaticamento, exercise: $0, sets: 1, rest: 10, overrideSeconds: 45)
            }
            + stretch.map {
                BlockPlan(phase: .stretching, exercise: $0, sets: 1, rest: 5, overrideSeconds: 40)
            }

        return Workout(
            title: "Pacchetto \(sport.title)",
            subtitle: "\(sport.tagline). Riscaldamento, lavoro, defaticamento e stretching dedicati.",
            focus: sport.tagline,
            goal: goal(for: sport),
            isPreset: true,
            blocks: blocks,
            sport: sport
        )
    }

    private static func load(for sport: Sport) -> Load {
        switch sport {
        case .corsa: return Load(warmupSeconds: 40, workSets: 2, workRest: 25)
        case .calcio: return Load(warmupSeconds: 45, workSets: 3, workRest: 30)
        case .tennis: return Load(warmupSeconds: 40, workSets: 2, workRest: 30)
        case .nuoto: return Load(warmupSeconds: 40, workSets: 2, workRest: 25)
        case .sci: return Load(warmupSeconds: 45, workSets: 3, workRest: 35)
        case .ciclismo: return Load(warmupSeconds: 40, workSets: 3, workRest: 30)
        case .snowboard: return Load(warmupSeconds: 45, workSets: 3, workRest: 35)
        case .canottaggio: return Load(warmupSeconds: 40, workSets: 3, workRest: 30)
        }
    }

    private static func goal(for sport: Sport) -> TrainingGoal {
        switch sport {
        case .corsa: return .prevenzione
        case .calcio: return .tonificazione
        case .tennis: return .prevenzione
        case .nuoto: return .mobilita
        case .sci: return .stabilita
        case .ciclismo: return .prevenzione
        case .snowboard: return .prevenzione
        case .canottaggio: return .core
        }
    }

    private static func choose(
        _ pool: [Exercise],
        count: Int,
        districts: [MuscleDistrict],
        excluding: [Exercise]
    ) -> [Exercise] {
        let available = pool.filter { candidate in
            !excluding.contains(where: { $0.uid == candidate.uid })
        }

        let sorted = available.sorted { first, second in
            let firstIndex = districts.firstIndex(of: first.district) ?? districts.count
            let secondIndex = districts.firstIndex(of: second.district) ?? districts.count
            if firstIndex != secondIndex { return firstIndex < secondIndex }
            return first.name.localizedCaseInsensitiveCompare(second.name) == .orderedAscending
        }

        var picked: [Exercise] = []
        var usedDistricts = Set<MuscleDistrict>()

        for exercise in sorted where !usedDistricts.contains(exercise.district) {
            picked.append(exercise)
            usedDistricts.insert(exercise.district)
            if picked.count == count { return picked }
        }

        for exercise in sorted where !picked.contains(where: { $0.uid == exercise.uid }) {
            picked.append(exercise)
            if picked.count == count { break }
        }

        return picked
    }
}
