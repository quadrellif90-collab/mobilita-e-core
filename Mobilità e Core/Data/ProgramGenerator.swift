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
        avoiding: Set<MuscleDistrict> = []
    ) -> [GeneratedDay] {
        let pool = pool(for: goal, exercises: exercises, ownedMask: ownedMask, avoiding: avoiding)
        guard !pool.isEmpty else { return [] }

        let count = max(1, min(5, days))
        let baseWork = max(3, min(9, minutes / 5))
        let workCount = max(3, min(9, baseWork + level.extraWork))
        let baseSets = max(2, min(3, minutes / 15))
        let sets = max(2, min(4, baseSets + level.extraSet))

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

            result.append(
                GeneratedDay(
                    index: day,
                    workout: Workout(
                        title: "\(goal.title) · giorno \(day + 1)",
                        subtitle: "circa \(minutes) min · generata dai tuoi esercizi, senza fretta",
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
        avoiding: Set<MuscleDistrict> = []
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

        return pool.sorted { first, second in
            first.name.localizedCaseInsensitiveCompare(second.name) == .orderedAscending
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
