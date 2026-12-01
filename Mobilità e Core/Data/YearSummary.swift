//
//  YearSummary.swift
//  Mobilità e Core
//

import Foundation

/// Un record dell'anno: il meglio di un esercizio con il giorno in cui è arrivato.
struct YearRecordItem: Identifiable {
    let exerciseID: String
    let name: String
    let symbol: String
    let category: ExerciseCategory
    /// "24 ripetizioni" oppure "3:20".
    let valueText: String
    let date: Date
    let attempts: Int

    var id: String { exerciseID }

    /// "12 mar 2026".
    var dateText: String {
        date.formatted(.dateTime.day().month(.abbreviated).year())
    }
}

/// Riepilogo delle sessioni di un anno, letto dallo storico.
struct YearSummary {
    let year: Int
    let sessions: Int
    let minutes: Int
    let reps: Int
    let sets: Int
    let activeDays: Int
    let topDistrict: MuscleDistrict?
    /// Quota di tempo del distretto più allenato, da 0 a 1.
    let districtShare: Double
    let bestMonth: Date?
    let records: [YearRecordItem]

    var sessionsText: String {
        sessions == 1 ? "1 sessione" : "\(sessions) sessioni"
    }

    var hours: Int {
        Int((Double(minutes) / 60).rounded())
    }

    var percent: Int {
        Int((districtShare * 100).rounded())
    }

    /// Riepilogo da condividere come testo.
    var shareText: String {
        var parts: [String] = []
        parts.append("Il tuo anno \(year)")
        parts.append("\(sessionsText) · \(hours) ore di movimento")
        parts.append("\(reps.formatted()) ripetizioni · \(sets.formatted()) serie · \(activeDays) giorni attivi")

        if let topDistrict {
            parts.append("Distretto più allenato: \(topDistrict.title) (\(percent)% del tempo)")
        }

        if let bestMonth {
            parts.append("Mese migliore: \(YearSummary.monthName(bestMonth))")
        }

        for record in records {
            parts.append("Record · \(record.name): \(record.valueText) (\(record.dateText))")
        }

        parts.append("Calcolato dalle sessioni in storico.")
        return parts.joined(separator: "\n")
    }

    /// "novembre".
    static func monthName(_ date: Date) -> String {
        date.formatted(.dateTime.month(.wide))
    }
}

extension YearSummary {
    /// Un builder per tenere insieme il meglio di ogni esercizio.
    private struct Builder {
        let name: String
        let symbol: String
        let category: ExerciseCategory
        let best: Int
        let isDuration: Bool
        let date: Date
        let attempts: Int
    }

    static func make(year: Int, sessions: [WorkoutSession], exercises: [Exercise]) -> YearSummary {
        let calendar = Calendar.current
        let yearSessions = sessions.filter { calendar.component(.year, from: $0.startedAt) == year }

        var lookup: [String: Exercise] = [:]
        for exercise in exercises {
            lookup[exercise.uid] = exercise
        }

        var reps = 0
        var sets = 0
        var seconds = 0
        var activeDays = Set<Date>()
        var monthSessions: [Int: Int] = [:]
        var monthMinutes: [Int: Int] = [:]
        var builders: [String: Builder] = [:]

        for session in yearSessions {
            reps += session.completedReps
            sets += session.completedSets
            seconds += session.durationSeconds
            activeDays.insert(calendar.startOfDay(for: session.startedAt))

            let month = calendar.component(.month, from: session.startedAt)
            monthSessions[month, default: 0] += 1
            monthMinutes[month, default: 0] += session.durationSeconds / 60

            for entry in session.entries {
                let isDuration = entry.reps == 0 && entry.seconds > 0
                let value = isDuration ? entry.seconds : entry.reps
                guard value > 0 else { continue }

                let exercise = lookup[entry.exerciseID]
                let existing = builders[entry.exerciseID]
                let attempts = (existing?.attempts ?? 0) + 1

                var best = value
                var bestDuration = isDuration
                var bestDate = session.startedAt

                if let existing {
                    if existing.isDuration == isDuration {
                        if existing.best > value {
                            best = existing.best
                            bestDate = existing.date
                        }
                    } else {
                        best = existing.best
                        bestDuration = existing.isDuration
                        bestDate = existing.date
                    }
                }

                builders[entry.exerciseID] = Builder(
                    name: existing?.name ?? exercise?.name ?? entry.name,
                    symbol: existing?.symbol ?? exercise?.symbol ?? entry.symbol,
                    category: existing?.category ?? exercise?.category ?? .mobilita,
                    best: best,
                    isDuration: bestDuration,
                    date: bestDate,
                    attempts: attempts
                )
            }
        }

        let records = builders
            .map { key, builder in
                YearRecordItem(
                    exerciseID: key,
                    name: builder.name,
                    symbol: builder.symbol,
                    category: builder.category,
                    valueText: builder.isDuration
                        ? builder.best.clockString
                        : "\(builder.best) ripetizioni",
                    date: builder.date,
                    attempts: builder.attempts
                )
            }
            .sorted { first, second in
                if first.attempts != second.attempts { return first.attempts > second.attempts }
                return first.date > second.date
            }
            .prefix(3)

        let districts = TrainingStatistics.districtStats(sessions: yearSessions, exercises: exercises)
        let districtSeconds = districts.reduce(0) { $0 + $1.seconds }
        let top = districts.max { $0.seconds < $1.seconds }
        let share = (districtSeconds > 0 && top != nil)
            ? Double(top?.seconds ?? 0) / Double(districtSeconds)
            : 0

        let bestMonthIndex = monthSessions.max { first, second in
            if first.value != second.value { return first.value < second.value }
            return (monthMinutes[first.key] ?? 0) < (monthMinutes[second.key] ?? 0)
        }?.key

        var bestMonth: Date?
        if let bestMonthIndex,
           let date = calendar.date(from: DateComponents(year: year, month: bestMonthIndex, day: 1)) {
            bestMonth = date
        }

        return YearSummary(
            year: year,
            sessions: yearSessions.count,
            minutes: seconds / 60,
            reps: reps,
            sets: sets,
            activeDays: activeDays.count,
            topDistrict: top?.district,
            districtShare: share,
            bestMonth: bestMonth,
            records: Array(records)
        )
    }
}
