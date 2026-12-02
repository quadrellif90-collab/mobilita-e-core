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
        ownedMask: Int
    ) -> [GeneratedDay] {
        let pool = pool(for: goal, exercises: exercises, ownedMask: ownedMask)
        guard !pool.isEmpty else { return [] }

        let count = max(1, min(5, days))
        let workCount = max(3, min(9, minutes / 5))
        let sets = max(2, min(3, minutes / 15))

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

    /// Gli esercizi che lavorano l'obiettivo e si fanno con gli attrezzi che hai.
    static func pool(for goal: TrainingGoal, exercises: [Exercise], ownedMask: Int) -> [Exercise] {
        let categories = categories(for: goal)

        return exercises
            .filter { exercise in
                OwnedEquipment.owns(exercise.equipment, mask: ownedMask)
                    && (exercise.goals.contains(goal) || categories.contains(exercise.category))
            }
            .sorted { first, second in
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
