//
//  SessionAnalytics.swift
//  Mobilità e Core
//

import Foundation

/// Record personali di un esercizio, aggregati su tutte le sessioni salvate.
struct ExerciseRecord: Identifiable {
    let exerciseID: String
    let name: String
    let symbol: String
    let category: ExerciseCategory
    let district: MuscleDistrict?
    let isDuration: Bool
    let bestReps: Int
    let bestSeconds: Int
    let totalReps: Int
    let totalSeconds: Int
    let totalSets: Int
    let lastDate: Date
    let bestWeightKg: Double?
    let bestWeightEquipment: Equipment?
    /// Le ripetizioni fatte con il peso più alto.
    let bestWeightReps: Int

    var id: String { exerciseID }

    /// "20" oppure "1:30"
    var primaryValue: String {
        isDuration ? bestSeconds.clockString : "\(bestReps)"
    }

    /// "rip" oppure "min"
    var primaryUnit: String {
        isDuration ? "min" : "rip"
    }

    /// "4 serie · 2:40" — serie completate e tempo totale su tutte le sessioni.
    var totalsText: String {
        "\(totalSets) serie · \(totalSeconds.clockString)"
    }

    /// "Manubri · 12 kg" quando il record è stato ottenuto con un carico.
    var weightText: String? {
        guard let weight = bestWeightKg, weight > 0 else { return nil }
        let name = bestWeightEquipment?.shortTitle ?? "Manubri"
        return "\(name) · \(BlockPlan.formattedWeight(weight)) kg"
    }

    /// "massimo stimato · 116,5 kg" dal peso e dalle ripetizioni del record:
    /// è una stima di Epley, non una prova massimale.
    var oneMaxText: String? {
        guard
            !isDuration,
            let weight = bestWeightKg,
            weight > 0,
            bestWeightReps > 0
        else { return nil }

        let estimation = PlateCalculator.oneMax(weight: weight, reps: bestWeightReps)
        return "massimo stimato · \(PlateCalculator.oneMaxText(estimation))"
    }
}

enum SessionAnalytics {
    static func records(from sessions: [WorkoutSession], exercises: [Exercise]) -> [ExerciseRecord] {
        var library: [String: Exercise] = [:]
        for exercise in exercises {
            library[exercise.uid] = exercise
        }
        var builders: [String: ExerciseRecord] = [:]

        for session in sessions {
            for entry in session.entries {
                let exercise = library[entry.exerciseID]
                let existing = builders[entry.exerciseID]
                let isDuration = exercise?.mode == .durata || (entry.reps == 0 && entry.seconds > 0)

                // Il peso più alto del record, con le ripetizioni fatte lì:
                // la stima del massimo usa quelle, non le ripetizioni migliori.
                let weight = entry.bestWeightKg ?? 0
                let previous = existing?.bestWeightKg ?? 0
                let weightReps: Int

                if weight > previous {
                    weightReps = entry.reps
                } else if weight == previous {
                    weightReps = max(existing?.bestWeightReps ?? 0, entry.reps)
                } else {
                    weightReps = existing?.bestWeightReps ?? 0
                }

                builders[entry.exerciseID] = ExerciseRecord(
                    exerciseID: entry.exerciseID,
                    name: existing?.name ?? entry.name,
                    symbol: existing?.symbol ?? entry.symbol,
                    category: exercise?.category ?? existing?.category ?? .mobilita,
                    district: exercise?.district ?? existing?.district,
                    isDuration: isDuration,
                    bestReps: max(existing?.bestReps ?? 0, entry.reps),
                    bestSeconds: max(existing?.bestSeconds ?? 0, entry.seconds),
                    totalReps: (existing?.totalReps ?? 0) + entry.reps,
                    totalSeconds: (existing?.totalSeconds ?? 0) + entry.seconds,
                    totalSets: (existing?.totalSets ?? 0) + entry.sets,
                    lastDate: max(existing?.lastDate ?? session.startedAt, session.startedAt),
                    bestWeightKg: max(
                        existing?.bestWeightKg ?? 0,
                        entry.bestWeightKg ?? 0
                    ),
                    bestWeightEquipment: existing?.bestWeightEquipment ?? entry.bestWeightSource,
                    bestWeightReps: weightReps
                )
            }
        }

        return builders.values.sorted { first, second in
            if first.lastDate != second.lastDate { return first.lastDate > second.lastDate }
            return first.name.localizedCaseInsensitiveCompare(second.name) == .orderedAscending
        }
    }

    static func activeDays(from sessions: [WorkoutSession]) -> Set<Date> {
        let calendar = Calendar.current
        return Set(sessions.map { calendar.startOfDay(for: $0.startedAt) })
    }

    /// Giorni consecutivi con almeno una sessione, contando da oggi (o da ieri).
    static func streak(from sessions: [WorkoutSession]) -> Int {
        let calendar = Calendar.current
        let days = activeDays(from: sessions)
        guard !days.isEmpty else { return 0 }

        let today = calendar.startOfDay(for: Date())
        var cursor = today

        if !days.contains(today) {
            guard
                let yesterday = calendar.date(byAdding: .day, value: -1, to: today),
                days.contains(yesterday)
            else {
                return 0
            }
            cursor = yesterday
        }

        var count = 0
        while days.contains(cursor) {
            count += 1
            guard let previous = calendar.date(byAdding: .day, value: -1, to: cursor) else { break }
            cursor = previous
        }
        return count
    }

    /// Blocchi di 7 giorni, dal più vecchio al più recente; il primo blocco finisce oggi.
    static func dayBlocks(weeks: Int) -> [[Date]] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        var blocks: [[Date]] = []

        for week in 0..<max(1, weeks) {
            var days: [Date] = []
            for offset in stride(from: week * 7 + 6, through: week * 7, by: -1) {
                if let day = calendar.date(byAdding: .day, value: -offset, to: today) {
                    days.append(day)
                }
            }
            blocks.append(days)
        }

        return blocks
    }

    static func lastSevenDays() -> [Date] {
        dayBlocks(weeks: 1).first ?? []
    }

    static func monthlyTotals(from sessions: [WorkoutSession]) -> (sessions: Int, minutes: Int, sets: Int) {
        let calendar = Calendar.current
        let now = Date()
        let current = sessions.filter { calendar.isDate($0.startedAt, equalTo: now, toGranularity: .month) }
        return (
            current.count,
            current.reduce(0) { $0 + $1.durationSeconds } / 60,
            current.reduce(0) { $0 + $1.completedSets }
        )
    }

    static func totalMinutes(from sessions: [WorkoutSession]) -> Int {
        sessions.reduce(0) { $0 + $1.durationSeconds } / 60
    }
}


// MARK: - Progressi per esercizio

/// Una volta in cui un esercizio è stato fatto in una sessione di storico.
struct ExerciseAttempt: Hashable {
    let date: Date
    let sets: Int
    let reps: Int
    let seconds: Int
    /// Il peso migliore di quella volta, quando l'esercizio usa un carico.
    let weight: Double?

    /// Ripetizioni, oppure secondi per gli esercizi a tempo.
    var value: Int {
        reps > 0 ? reps : seconds
    }
}

/// Andamento di un esercizio: le ultime otto volte, il meglio, i totali e la variazione.
struct ExerciseProgress {
    let exerciseID: String
    let isDuration: Bool
    /// Dal più vecchio al più recente, al massimo otto.
    let attempts: [ExerciseAttempt]
    let best: Int
    let totalReps: Int
    let totalSeconds: Int
    let totalSets: Int
    /// Quante volte l'esercizio compare nello storico, anche oltre le otto mostrate.
    let count: Int

    /// "min" oppure "rip".
    var unit: String {
        isDuration ? "min" : "rip"
    }

    var bestText: String {
        isDuration ? best.clockString : "\(best)"
    }

    var totalText: String {
        isDuration ? totalSeconds.clockString : "\(totalReps)"
    }

    /// Differenza fra l'ultima volta e quella prima, in ripetizioni o secondi.
    var change: Int? {
        guard attempts.count >= 2, let last = attempts.last else { return nil }
        return last.value - attempts[attempts.count - 2].value
    }

    var changeText: String {
        guard let change else { return "—" }
        if change == 0 { return "0" }
        return "\(change > 0 ? "+" : "−")\(abs(change))"
    }

    /// "12 nov" dell'ultima volta.
    var lastDateText: String? {
        attempts.last?.date.formatted(.dateTime.day().month(.abbreviated))
    }

    var firstDateText: String? {
        attempts.first?.date.formatted(.dateTime.day().month(.abbreviated))
    }

    /// La stima del massimo per una ripetizione, dalla volta con la stima più
    /// alta: nil senza carico o per gli esercizi a tempo.
    var oneMax: Double? {
        attempts
            .compactMap { attempt -> Double? in
                guard let weight = attempt.weight, weight > 0, attempt.reps > 0 else { return nil }
                return PlateCalculator.oneMax(weight: weight, reps: attempt.reps)
            }
            .max()
    }
}

extension SessionAnalytics {
    /// Storico di un esercizio: le ultime otto volte, il meglio, i totali e la variazione.
    static func progress(for exercise: Exercise, sessions: [WorkoutSession]) -> ExerciseProgress? {
        var attempts: [ExerciseAttempt] = []

        for session in sessions.sorted(by: { $0.startedAt < $1.startedAt }) {
            for entry in session.entries where entry.exerciseID == exercise.uid {
                attempts.append(
                    ExerciseAttempt(
                        date: session.startedAt,
                        sets: entry.sets,
                        reps: entry.reps,
                        seconds: entry.seconds,
                        weight: entry.bestWeightKg
                    )
                )
            }
        }

        guard !attempts.isEmpty else { return nil }

        return ExerciseProgress(
            exerciseID: exercise.uid,
            isDuration: exercise.mode == .durata,
            attempts: Array(attempts.suffix(8)),
            best: attempts.map(\.value).max() ?? 0,
            totalReps: attempts.reduce(0) { $0 + $1.reps },
            totalSeconds: attempts.reduce(0) { $0 + $1.seconds },
            totalSets: attempts.reduce(0) { $0 + $1.sets },
            count: attempts.count
        )
    }
}
