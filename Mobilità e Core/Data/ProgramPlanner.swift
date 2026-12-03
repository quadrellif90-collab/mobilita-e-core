//
//  ProgramPlanner.swift
//  Mobilità e Core
//
//  Quattro settimane: il volume sale e la quarta è di scarico.
//

import Foundation

/// Una settimana del piano: i giorni e se è quella di scarico.
struct PlanWeek: Identifiable {
    let index: Int
    let days: [GeneratedDay]
    let isDeload: Bool

    var id: Int { index }

    var totalMinutes: Int {
        days.reduce(0) { $0 + $1.workout.estimatedMinutes }
    }
}

/// Compone il piano di quattro settimane con le stesse regole del generatore.
enum ProgramPlanner {
    static let weekCount = 4

    static func plan(
        goal: TrainingGoal,
        days: Int,
        minutes: Int,
        exercises: [Exercise],
        ownedMask: Int,
        level: ExperienceLevel,
        avoiding: Set<MuscleDistrict> = [],
        wanted: Set<MovementType> = [],
        avoidedMovements: Set<MovementType> = []
    ) -> [PlanWeek] {
        var weeks: [PlanWeek] = []

        for week in 1...weekCount {
            let deload = week == weekCount

            let generated = ProgramGenerator.generate(
                goal: goal,
                days: days,
                minutes: minutes,
                exercises: exercises,
                ownedMask: ownedMask,
                level: level,
                avoiding: avoiding,
                week: week,
                extraSets: week == 1 || deload ? 0 : 1,
                extraWork: deload ? -2 : (week == 3 ? 1 : 0),
                setsOverride: deload ? 1 : nil,
                wanted: wanted,
                avoidedMovements: avoidedMovements
            )

            weeks.append(PlanWeek(index: week, days: generated, isDeload: deload))
        }

        return weeks
    }
}
