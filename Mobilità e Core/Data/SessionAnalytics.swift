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
                    bestWeightEquipment: existing?.bestWeightEquipment ?? entry.bestWeightSource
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
