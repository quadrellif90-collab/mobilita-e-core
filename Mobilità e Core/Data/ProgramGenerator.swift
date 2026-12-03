//
//  ProgramGenerator.swift
//  Mobilità e Core
//
//  Genera la settimana da obiettivo, giorni, minuti e attrezzi che hai.
//

import Foundation

/// Un giorno della settimana generata.
struct GeneratedDay: Identifiable {
    let index: Int
    let workout: Workout

    var id: Int { index }
}

/// Compone la settimana con gli esercizi della libreria: nessuna AI, solo regole.
enum ProgramGenerator {
    static let minuteOptions = [15, 20, 30, 40]

    static func generate(
        goal: TrainingGoal,
        days: Int,
        minutes: Int,
        exercises: [Exercise],
        ownedMask: Int,
        level: ExperienceLevel = .intermedio,
        avoiding: Set<MuscleDistrict> = [],
        week: Int = 0,
        extraSets: Int = 0,
        extraWork: Int = 0,
        setsOverride: Int? = nil,
        wanted: Set<MovementType> = [],
        avoidedMovements: Set<MovementType> = []
    ) -> [GeneratedDay] {
        let pool = pool(
            for: goal,
            exercises: exercises,
            ownedMask: ownedMask,
            avoiding: avoiding,
            wanted: wanted,
            avoidedMovements: avoidedMovements
        )
        guard !pool.isEmpty else { return [] }

        let count = max(1, min(5, days))
        let baseWork = max(3, min(9, minutes / 5))
        let workCount = max(3, min(9, baseWork + level.extraWork + extraWork))
        let baseSets = max(2, min(3, minutes / 15))
        let sets = setsOverride ?? max(2, min(4, baseSets + level.extraSet + extraSets))

        var result: [GeneratedDay] = []

        for day in 0..<count {
            // Ogni giorno comincia da un esercizio diverso e non lo ripete.
            let start = day % pool.count
            let ordered = Array(pool[start...]) + Array(pool[..<start])
            let picked = Array(ordered.prefix(workCount))

            let blocks = picked.map { exercise in
                BlockPlan(
                    phase: .lavoro,
                    exercise: exercise,
                    sets: sets,
                    rest: exercise.defaultRest
                )
            }

            let districts = Set(picked.map { $0.district })

            let title = week > 0
                ? "\(goal.title) · S\(week) giorno \(day + 1)"
                : "\(goal.title) · giorno \(day + 1)"
            let subtitle = week > 0
                ? "settimana \(week) · circa \(minutes) min, senza fretta"
                : "circa \(minutes) min · generata dai tuoi esercizi, senza fretta"

            result.append(
                GeneratedDay(
                    index: day,
                    workout: Workout(
                        title: title,
                        subtitle: subtitle,
                        focus: districts.map { $0.title }.sorted().joined(separator: ", "),
                        goal: goal,
                        isPreset: false,
                        blocks: blocks
                    )
                )
            )
        }

        return result
    }

    /// Gli esercizi che lavorano l'obiettivo, si fanno con gli attrezzi che hai e
    /// non caricano i distretti da proteggere: di questi resta la mobilità dolce.
    static func pool(
        for goal: TrainingGoal,
        exercises: [Exercise],
        ownedMask: Int,
        avoiding: Set<MuscleDistrict> = [],
        wanted: Set<MovementType> = [],
        avoidedMovements: Set<MovementType> = []
    ) -> [Exercise] {
        let categories = categories(for: goal)

        let matching = exercises.filter { exercise in
            OwnedEquipment.owns(exercise.equipment, mask: ownedMask)
                && (exercise.goals.contains(goal) || categories.contains(exercise.category))
        }

        let pool: [Exercise]
        if avoiding.isEmpty {
            pool = matching
        } else {
            let safe = matching.filter { !avoiding.contains($0.district) }
            let gentle = matching.filter { avoiding.contains($0.district) && $0.category == .mobilita }
            let combined = safe + gentle
            pool = combined.isEmpty ? matching : combined
        }

        // I movimenti da evitare tolgono gli esercizi che fanno solo quelli;
        // i movimenti da fare mettono avanti gli esercizi che li contengono.
        let filtered: [Exercise]
        if avoidedMovements.isEmpty {
            filtered = pool
        } else {
            let allowed = pool.filter { exercise in
                exercise.movements.isEmpty || !exercise.movements.isSubset(of: avoidedMovements)
            }
            filtered = allowed.isEmpty ? pool : allowed
        }

        return filtered.sorted { first, second in
            if !wanted.isEmpty {
                let firstMatch = !first.movements.isDisjoint(with: wanted)
                let secondMatch = !second.movements.isDisjoint(with: wanted)

                if firstMatch != secondMatch {
                    return firstMatch
                }
            }

            return first.name.localizedCaseInsensitiveCompare(second.name) == .orderedAscending
        }
    }

    private static func categories(for goal: TrainingGoal) -> [ExerciseCategory] {
        switch goal {
        case .mobilita: return [.mobilita]
        case .stabilita: return [.stabilita, .core]
        case .core: return [.core, .stabilita]
        case .tonificazione: return [.tonificazione]
        case .prevenzione: return [.prevenzione]
        case .recuperoInfortuni: return [.recupero]
        case .cut: return [.tonificazione, .core]
        }
    }
}
