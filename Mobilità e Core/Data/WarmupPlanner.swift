//
//  WarmupPlanner.swift
//  Mobilità e Core
//

import Foundation

/// Il riscaldamento proposto prima di una scheda: due esercizi di mobilità
/// sui distretti della scheda, con una serie e la loro durata.
enum WarmupPlanner {
    struct Suggestion {
        let exercises: [Exercise]

        var isAvailable: Bool {
            !exercises.isEmpty
        }

        var blocks: [BlockPlan] {
            exercises.map { exercise in
                BlockPlan(
                    phase: .riscaldamento,
                    exercise: exercise,
                    sets: 1,
                    rest: 10,
                    overrideSeconds: max(20, exercise.defaultSeconds)
                )
            }
        }
    }

    static func suggestion(for workout: Workout, exercises: [Exercise]) -> Suggestion {
        let districts = workout.blocks.map(\.district)
        let alreadyUsed = Set(workout.blocks.map(\.exerciseID))

        let mobility = exercises.filter { exercise in
            let isMobility = exercise.category == .mobilita || exercise.goals.contains(.mobilita)
            return isMobility && !alreadyUsed.contains(exercise.uid)
        }

        var picked: [Exercise] = []

        for district in districts where picked.count < 2 {
            let match = mobility.first { candidate in
                candidate.district == district && !picked.contains { $0.uid == candidate.uid }
            }

            if let match {
                picked.append(match)
            }
        }

        for exercise in mobility where picked.count < 2 {
            if !picked.contains(where: { $0.uid == exercise.uid }) {
                picked.append(exercise)
            }
        }

        return Suggestion(exercises: picked)
    }
}
