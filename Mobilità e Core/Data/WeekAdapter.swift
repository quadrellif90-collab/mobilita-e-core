//
//  WeekAdapter.swift
//  Mobilità e Core
//
//  «Alleggerisci la settimana»: copia i giorni che restano con una serie in meno.
//

import Foundation

/// Il risultato di «alleggerisci»: le copie da salvare e il programma aggiornato.
struct LightenedWeek {
    let workouts: [Workout]
    let program: [Int: UUID]

    var dayCount: Int { workouts.count }
}

enum WeekAdapter {
    /// Copia le schede dei giorni che restano togliendo una serie. Le schede
    /// originali non si toccano: si possono riassegnare quando serve.
    static func lighten(
        program: [Int: UUID],
        workouts: [Workout],
        from day: Int
    ) -> LightenedWeek {
        var updated = program
        var copies: [Workout] = []

        for index in max(0, min(6, day))...6 {
            guard
                let uid = program[index],
                let workout = workouts.first(where: { $0.uid == uid })
            else { continue }

            let copy = lightCopy(of: workout)
            copies.append(copy)
            updated[index] = copy.uid
        }

        return LightenedWeek(workouts: copies, program: updated)
    }

    /// La stessa scheda con una serie in meno e «leggera» nel titolo.
    static func lightCopy(of workout: Workout) -> Workout {
        let blocks = workout.blocks.map { block -> BlockPlan in
            var light = block
            light.sets = max(1, block.sets - 1)
            return light
        }

        return Workout(
            title: "\(workout.title) · leggera",
            subtitle: workout.subtitle,
            focus: workout.focus,
            goal: workout.goal,
            isPreset: false,
            blocks: blocks,
            sport: workout.sport,
            isCircuit: workout.isCircuit,
            rounds: workout.rounds,
            roundRestSeconds: workout.roundRestSeconds
        )
    }
}
