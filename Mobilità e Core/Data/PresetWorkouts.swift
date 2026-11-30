//
//  PresetWorkouts.swift
//  Mobilità e Core
//

import Foundation

/// Costruisce le schede predefinite, una per obiettivo, a partire dagli esercizi della libreria.
enum PresetWorkouts {

    static func makeWorkouts(from exercises: [Exercise]) -> [Workout] {
        guard !exercises.isEmpty else { return [] }

        let mobility = exercises.filter { $0.category == .mobilita }
        let recovery = exercises.filter { $0.category == .recupero }
        let stretching = exercises.filter { $0.category == .stretching }

        func withGoal(_ goal: TrainingGoal, _ categories: [ExerciseCategory]) -> [Exercise] {
            exercises.filter { $0.goals.contains(goal) && categories.contains($0.category) }
        }

        func ordered(_ pool: [Exercise], districts: [MuscleDistrict]) -> [Exercise] {
            pool.sorted { first, second in
                let firstIndex = districts.firstIndex(of: first.district) ?? districts.count
                let secondIndex = districts.firstIndex(of: second.district) ?? districts.count
                if firstIndex != secondIndex { return firstIndex < secondIndex }
                return first.name.localizedCaseInsensitiveCompare(second.name) == .orderedAscending
            }
        }

        func choose(_ pool: [Exercise], _ count: Int, districts: [MuscleDistrict] = [], excluding: [Exercise] = []) -> [Exercise] {
            let available = pool.filter { candidate in
                !excluding.contains(where: { $0.uid == candidate.uid })
            }
            let sorted = ordered(available, districts: districts)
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

        func blocks(_ picked: [Exercise], phase: Phase, sets: Int, rest: Int, seconds: Int? = nil) -> [BlockPlan] {
            picked.map { BlockPlan(phase: phase, exercise: $0, sets: sets, rest: rest, overrideSeconds: seconds) }
        }

        let warmupDistricts: [MuscleDistrict] = [.anche, .colonna, .spalle, .caviglie, .scapole, .ginocchia]
        let stretchDistricts: [MuscleDistrict] = [.anche, .ginocchia, .glutei, .schiena, .caviglie]

        var workouts: [Workout] = []

        // 1. Mobilità quotidiana
        let mobilityWarmup = choose(mobility, 3, districts: warmupDistricts)
        workouts.append(
            Workout(
                title: "Mobilità quotidiana",
                subtitle: "Articolazioni libere in venti minuti, da fare anche nei giorni di riposo.",
                focus: "Anche, colonna e spalle",
                goal: .mobilita,
                isPreset: true,
                blocks:
                    blocks(mobilityWarmup, phase: .riscaldamento, sets: 1, rest: 10)
                    + blocks(choose(mobility, 7, districts: [.caviglie, .ginocchia, .scapole, .polsi, .collo, .piedi, .colonna, .anche], excluding: mobilityWarmup), phase: .lavoro, sets: 2, rest: 10)
                    + blocks(choose(recovery, 2, districts: [.colonna, .spalle]), phase: .defaticamento, sets: 1, rest: 10, seconds: 45)
                    + blocks(choose(stretching, 3, districts: stretchDistricts), phase: .stretching, sets: 1, rest: 5)
            )
        )

        // 2. Core solido
        workouts.append(
            Workout(
                title: "Core solido",
                subtitle: "Addome profondo, bacino controllato e zero tensione sulla zona lombare.",
                focus: "Core, glutei e schiena",
                goal: .core,
                isPreset: true,
                blocks:
                    blocks(choose(mobility, 3, districts: warmupDistricts), phase: .riscaldamento, sets: 1, rest: 10)
                    + blocks(choose(withGoal(.core, [.core, .stabilita]), 6, districts: [.core, .glutei, .schiena, .colonna]), phase: .lavoro, sets: 3, rest: 25)
                    + blocks(choose(recovery, 2, districts: [.core, .colonna]), phase: .defaticamento, sets: 1, rest: 10, seconds: 45)
                    + blocks(choose(stretching, 3, districts: [.glutei, .colonna, .schiena]), phase: .stretching, sets: 1, rest: 5)
            )
        )

        // 3. Stabilità e controllo
        workouts.append(
            Workout(
                title: "Stabilità e controllo",
                subtitle: "Equilibrio su una gamba, spalle e caviglie che reggono il carico.",
                focus: "Ginocchia, caviglie e spalle",
                goal: .stabilita,
                isPreset: true,
                blocks:
                    blocks(choose(mobility, 3, districts: warmupDistricts), phase: .riscaldamento, sets: 1, rest: 10)
                    + blocks(choose(withGoal(.stabilita, [.stabilita, .prevenzione]), 6, districts: [.ginocchia, .glutei, .caviglie, .spalle, .scapole, .anche]), phase: .lavoro, sets: 3, rest: 30)
                    + blocks(choose(recovery, 2, districts: [.scapole, .colonna]), phase: .defaticamento, sets: 1, rest: 10, seconds: 40)
                    + blocks(choose(stretching, 3, districts: [.caviglie, .ginocchia, .anche]), phase: .stretching, sets: 1, rest: 5)
            )
        )

        // 4. Ritorno dopo infortunio
        workouts.append(
            Workout(
                title: "Ritorno dopo infortunio",
                subtitle: "Carico basso e movimenti controllati per riprendere fiducia nel gesto.",
                focus: "Rientro graduale",
                goal: .recuperoInfortuni,
                isPreset: true,
                blocks:
                    blocks(choose(mobility, 3, districts: warmupDistricts), phase: .riscaldamento, sets: 1, rest: 15, seconds: 30)
                    + blocks(choose(withGoal(.recuperoInfortuni, [.recupero, .stabilita]), 5, districts: [.ginocchia, .glutei, .caviglie, .spalle, .colonna]), phase: .lavoro, sets: 2, rest: 40)
                    + blocks(choose(recovery, 2, districts: [.colonna, .core]), phase: .defaticamento, sets: 1, rest: 10, seconds: 60)
                    + blocks(choose(stretching, 3, districts: [.ginocchia, .glutei, .schiena]), phase: .stretching, sets: 1, rest: 8, seconds: 40)
            )
        )

        // 5. Prevenzione infortuni
        workouts.append(
            Workout(
                title: "Prevenzione infortuni",
                subtitle: "I punti deboli più frequenti: spalle, ginocchia e caviglie al sicuro.",
                focus: "Spalle, ginocchia e caviglie",
                goal: .prevenzione,
                isPreset: true,
                blocks:
                    blocks(choose(mobility, 3, districts: warmupDistricts), phase: .riscaldamento, sets: 1, rest: 10)
                    + blocks(choose(withGoal(.prevenzione, [.prevenzione, .stabilita]), 6, districts: [.ginocchia, .scapole, .caviglie, .anche, .spalle, .schiena]), phase: .lavoro, sets: 2, rest: 30)
                    + blocks(choose(recovery, 2, districts: [.scapole, .colonna]), phase: .defaticamento, sets: 1, rest: 10, seconds: 40)
                    + blocks(choose(stretching, 3, districts: stretchDistricts), phase: .stretching, sets: 1, rest: 5)
            )
        )

        // 6. Tonificazione total body
        workouts.append(
            Workout(
                title: "Tonificazione total body",
                subtitle: "Forza a corpo libero per gambe, glutei e spinta, senza attrezzi.",
                focus: "Gambe, glutei e spinta",
                goal: .tonificazione,
                isPreset: true,
                blocks:
                    blocks(choose(mobility, 3, districts: warmupDistricts), phase: .riscaldamento, sets: 1, rest: 10)
                    + blocks(choose(withGoal(.tonificazione, [.tonificazione, .core]), 6, districts: [.ginocchia, .glutei, .spalle, .schiena, .core, .caviglie]), phase: .lavoro, sets: 3, rest: 45)
                    + blocks(choose(recovery, 2, districts: [.core, .colonna]), phase: .defaticamento, sets: 1, rest: 10, seconds: 40)
                    + blocks(choose(stretching, 3, districts: stretchDistricts), phase: .stretching, sets: 1, rest: 5)
            )
        )

        // 7. Cut e definizione
        workouts.append(
            Workout(
                title: "Cut e definizione",
                subtitle: "Circuito denso con recuperi brevi: più lavoro nella stessa mezz'ora.",
                focus: "Full body a corpo libero",
                goal: .cut,
                isPreset: true,
                blocks:
                    blocks(choose(mobility, 3, districts: warmupDistricts), phase: .riscaldamento, sets: 1, rest: 10)
                    + blocks(choose(withGoal(.cut, [.tonificazione, .core]), 8, districts: [.ginocchia, .core, .glutei, .spalle, .caviglie, .schiena, .anche]), phase: .lavoro, sets: 3, rest: 20)
                    + blocks(choose(recovery, 1, districts: [.core]), phase: .defaticamento, sets: 1, rest: 10, seconds: 40)
                    + blocks(choose(stretching, 2, districts: stretchDistricts), phase: .stretching, sets: 1, rest: 5)
            )
        )

        return workouts
    }
}
