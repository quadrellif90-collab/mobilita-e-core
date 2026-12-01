//
//  MonthlyReport.swift
//  Mobilità e Core
//

import Foundation

/// Il riepilogo di un mese, per la schermata Report e per il PDF.
struct MonthlyReport {
    struct Comparison {
        let sessions: Int
        let minutes: Int
        let minutesPerSession: Double
    }

    let monthStart: Date
    let sessions: [WorkoutSession]
    let minutes: Int
    let sets: Int
    let reps: Int
    let topDistrict: MuscleDistrict?
    /// Quota di tempo del distretto più allenato, da 0 a 1.
    let districtShare: Double
    let comparison: Comparison
    let hasPreviousMonth: Bool
    /// Minuti per ogni settimana del mese, dalla prima all'ultima.
    let weeklyMinutes: [Int]
    /// Note scritte a fine sessione, le più recenti prima.
    let notes: [String]
    /// Sforzo medio delle sessioni che lo hanno segnato, oppure nil.
    let averageEffort: Double?

    var minutesPerSession: Double {
        sessions.isEmpty ? 0 : Double(minutes) / Double(sessions.count)
    }
}

extension MonthlyReport {
    static func make(month: Date, sessions: [WorkoutSession], exercises: [Exercise]) -> MonthlyReport {
        let calendar = Calendar.current
        let inMonth = sessions
            .filter { calendar.isDate($0.startedAt, equalTo: month, toGranularity: .month) }
            .sorted { $0.startedAt < $1.startedAt }

        let minutes = inMonth.reduce(0) { $0 + $1.durationSeconds } / 60
        let sets = inMonth.reduce(0) { $0 + $1.completedSets }
        let reps = inMonth.reduce(0) { $0 + $1.completedReps }

        let previousMonth = calendar.date(byAdding: .month, value: -1, to: month) ?? month
        let previous = sessions.filter {
            calendar.isDate($0.startedAt, equalTo: previousMonth, toGranularity: .month)
        }
        let previousMinutes = previous.reduce(0) { $0 + $1.durationSeconds } / 60
        let previousPerSession = previous.isEmpty
            ? 0
            : Double(previousMinutes) / Double(previous.count)

        let districts = TrainingStatistics.districtStats(sessions: inMonth, exercises: exercises)
        let districtSeconds = districts.reduce(0) { $0 + $1.seconds }
        let top = districts.max { $0.seconds < $1.seconds }
        let share = (districtSeconds > 0 && top != nil)
            ? Double(top?.seconds ?? 0) / Double(districtSeconds)
            : 0

        var weekly = [Int](repeating: 0, count: 5)
        for session in inMonth {
            let day = calendar.component(.day, from: session.startedAt)
            let index = min(4, max(0, (day - 1) / 7))
            weekly[index] += session.durationSeconds / 60
        }

        let notes = inMonth
            .filter { !$0.note.isEmpty }
            .sorted { $0.startedAt > $1.startedAt }
            .map(\.note)

        let efforts = inMonth.map(\.effort).filter { $0 > 0 }
        let effort = efforts.isEmpty
            ? nil
            : Double(efforts.reduce(0, +)) / Double(efforts.count)

        return MonthlyReport(
            monthStart: month,
            sessions: inMonth,
            minutes: minutes,
            sets: sets,
            reps: reps,
            topDistrict: top?.district,
            districtShare: share,
            comparison: Comparison(
                sessions: inMonth.count - previous.count,
                minutes: minutes - previousMinutes,
                minutesPerSession: (inMonth.isEmpty ? 0 : Double(minutes) / Double(inMonth.count)) - previousPerSession
            ),
            hasPreviousMonth: !previous.isEmpty,
            weeklyMinutes: weekly,
            notes: notes,
            averageEffort: effort
        )
    }

    /// "Novembre 2026".
    static func monthTitle(_ date: Date) -> String {
        date.formatted(.dateTime.month(.wide).year()).capitalized
    }

    /// "3 nov".
    static func dayText(_ date: Date) -> String {
        date.formatted(.dateTime.day().month(.abbreviated))
    }
}
