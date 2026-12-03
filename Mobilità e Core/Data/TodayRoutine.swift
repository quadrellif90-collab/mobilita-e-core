//
//  TodayRoutine.swift
//  Mobilità e Core
//

import Foundation

/// La seduta pronta per oggi, quando il programma non ne ha una: nasce da
/// profilo, valutazione del movimento, diario del dolore e rotazione dei
/// distretti. Nessuna AI, nessun server.
struct TodayRoutine {
    let minutes: Int
    let exercises: [Exercise]
    let reason: String
    let goal: TrainingGoal

    var isAvailable: Bool { !exercises.isEmpty }

    /// Due serie da dieci minuti in su, una serie quando il tempo è poco.
    var sets: Int { minutes >= 10 ? 2 : 1 }

    var blocks: [BlockPlan] {
        exercises.map { exercise in
            BlockPlan(
                phase: .lavoro,
                exercise: exercise,
                sets: sets,
                rest: exercise.defaultRest
            )
        }
    }

    /// I distretti toccati, una volta ciascuno.
    var focus: String {
        var seen = Set<String>()
        return exercises
            .map { $0.district.title }
            .filter { seen.insert($0).inserted }
            .joined(separator: ", ")
    }

    /// La scheda da passare al player: non viene salvata fra le schede.
    func workout() -> Workout {
        Workout(
            title: "Routine di oggi",
            subtitle: "circa \(minutes) min · \(reason)",
            focus: focus,
            goal: goal,
            isPreset: false,
            blocks: blocks
        )
    }
}

/// Le regole della routine di oggi.
enum TodayRoutinePlanner {
    static let minutesKey = "todayRoutineMinutes"
    static let minuteOptions = [5, 10, 15]

    /// Un esercizio ogni due minuti, da tre a otto, scelto per distretto.
    static func suggestion(
        profile: Profile,
        exercises: [Exercise],
        minutes: Int,
        pain: [MuscleDistrict: Int],
        weak: [MuscleDistrict],
        ownedMask: Int,
        dayIndex: Int,
        rotation: Int = 0
    ) -> TodayRoutine {
        let length = max(5, min(15, minutes))
        let count = max(3, min(8, length / 2))
        let strongestPain = pain.values.max() ?? 0
        let recover = strongestPain >= 5

        var categories: Set<ExerciseCategory> = [.mobilita, .stretching, .recupero, .stabilita]
        if recover {
            categories = [.mobilita, .stretching, .recupero]
        } else if length >= 15 {
            categories.insert(.core)
        }

        let pool = exercises.filter { exercise in
            OwnedEquipment.owns(exercise.equipment, mask: ownedMask)
                && categories.contains(exercise.category)
        }

        guard !pool.isEmpty else {
            return TodayRoutine(minutes: length, exercises: [], reason: "", goal: .mobilita)
        }

        // Prima i distretti che fanno male, poi le zone deboli della
        // valutazione, poi quelli da proteggere, infine la rotazione del giorno.
        var priority: [MuscleDistrict] = []

        let painful = pain
            .filter { $0.value > 0 }
            .sorted { first, second in
                if first.value != second.value { return first.value > second.value }
                return first.key.title < second.key.title
            }
            .map(\.key)

        for district in painful where !priority.contains(district) {
            priority.append(district)
        }
        for district in weak where !priority.contains(district) {
            priority.append(district)
        }
        for district in profile.protectedDistricts where !priority.contains(district) {
            priority.append(district)
        }

        let others = MuscleDistrict.allCases.filter { $0 != .fullBody && !priority.contains($0) }
        priority += rotated(others, by: dayIndex + rotation)

        let sortedPool = pool.sorted { first, second in
            first.name.localizedCaseInsensitiveCompare(second.name) == .orderedAscending
        }

        var picked: [Exercise] = []
        var usedDistricts = Set<MuscleDistrict>()

        for district in priority where picked.count < count {
            guard !usedDistricts.contains(district) else { continue }
            guard let match = sortedPool.first(where: { exercise in
                exercise.district == district && !picked.contains { $0.uid == exercise.uid }
            }) else { continue }

            picked.append(match)
            usedDistricts.insert(district)
        }

        for exercise in rotated(sortedPool, by: rotation) where picked.count < count {
            if !picked.contains(where: { $0.uid == exercise.uid }) {
                picked.append(exercise)
            }
        }

        return TodayRoutine(
            minutes: length,
            exercises: picked,
            reason: reason(
                painful: painful,
                weak: weak,
                limitations: profile.limitationsText,
                strongestPain: strongestPain
            ),
            goal: recover ? .recuperoInfortuni : .mobilita
        )
    }

    /// Perché la routine è fatta così, in una frase.
    private static func reason(
        painful: [MuscleDistrict],
        weak: [MuscleDistrict],
        limitations: String,
        strongestPain: Int
    ) -> String {
        var parts: [String] = []

        if strongestPain >= 5, !painful.isEmpty {
            let names = painful.prefix(2).map { $0.title.lowercased() }.joined(separator: " e ")
            parts.append("Recupero: il fastidio su \(names) chiede una seduta leggera.")
        } else if let first = painful.first {
            parts.append("Mobilità dolce su \(first.title.lowercased()).")
        } else if !weak.isEmpty {
            let names = weak.prefix(2).map { $0.title.lowercased() }.joined(separator: " e ")
            parts.append("Le zone più deboli della valutazione: \(names).")
        } else {
            parts.append("Una routine di mobilità per la giornata.")
        }

        if !limitations.isEmpty {
            parts.append("Proteggo \(limitations.lowercased()).")
        }

        return parts.joined(separator: " ")
    }

    /// Ruota l'elenco, così «Cambiala» e i giorni cambiano l'ordine.
    private static func rotated<T>(_ items: [T], by offset: Int) -> [T] {
        guard !items.isEmpty else { return [] }

        let start = ((offset % items.count) + items.count) % items.count
        return Array(items[start...]) + Array(items[..<start])
    }
}
