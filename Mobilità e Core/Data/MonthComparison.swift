//
//  MonthComparison.swift
//  Mobilità e Core
//

import Foundation

/// I totali di un mese.
struct MonthTotals {
    let monthStart: Date
    let sessions: Int
    let minutes: Int
    let sets: Int
    let reps: Int

    var minutesPerSession: Double {
        sessions > 0 ? Double(minutes) / Double(sessions) : 0
    }
}

/// Un esercizio cresciuto da un mese all'altro.
struct MonthExerciseGrowth: Identifiable {
    let exerciseID: String
    let name: String
    let symbol: String
    let isDuration: Bool
    let fromValue: Int
    let toValue: Int

    var id: String { exerciseID }

    var change: Int {
        toValue - fromValue
    }

    /// "+8 rip" oppure "+1:20".
    var changeText: String {
        "\(change >= 0 ? "+" : "−")\(isDuration ? abs(change).clockString : "\(abs(change)) rip")"
    }

    /// "12 → 20" oppure "2:10 → 3:30".
    var valuesText: String {
        "\(valueText(fromValue)) → \(valueText(toValue))"
    }

    private func valueText(_ value: Int) -> String {
        isDuration ? value.clockString : "\(value)"
    }
}

/// Il confronto tra due mesi, con i totali e i tre esercizi cresciuti di più.
struct MonthComparison {
    let first: MonthTotals
    let second: MonthTotals
    let growth: [MonthExerciseGrowth]

    var shareText: String {
        var parts: [String] = []
        parts.append("Confronto mesi")
        parts.append(line(first))
        parts.append(line(second))
        parts.append("Minuti a sessione: \(MonthComparisonNumber.decimal(first.minutesPerSession)) → \(MonthComparisonNumber.decimal(second.minutesPerSession))")

        if growth.isEmpty {
            parts.append("Nessun esercizio in crescita fra i due mesi.")
        } else {
            for item in growth {
                parts.append("\(item.name): \(item.valuesText) (\(item.changeText))")
            }
        }

        return parts.joined(separator: "\n")
    }

    private func line(_ totals: MonthTotals) -> String {
        let month = totals.monthStart.formatted(.dateTime.month(.wide).year()).capitalized
        return "\(month): \(totals.sessions) sessioni · \(totals.minutes) minuti · \(totals.sets) serie · \(totals.reps) ripetizioni"
    }
}

enum MonthComparisonNumber {
    /// "26,5".
    static func decimal(_ value: Double) -> String {
        let rounded = (value * 10).rounded() / 10

        if rounded == rounded.rounded() {
            return "\(Int(rounded.rounded()))"
        }

        return String(format: "%.1f", rounded).replacingOccurrences(of: ".", with: ",")
    }
}

enum MonthComparisonBuilder {
    static func make(
        first: Date,
        second: Date,
        sessions: [WorkoutSession]
    ) -> MonthComparison {
        let calendar = Calendar.current

        func totals(of month: Date) -> MonthTotals {
            let inMonth = sessions.filter {
                calendar.isDate($0.startedAt, equalTo: month, toGranularity: .month)
            }

            return MonthTotals(
                monthStart: month,
                sessions: inMonth.count,
                minutes: inMonth.reduce(0) { $0 + $1.durationSeconds } / 60,
                sets: inMonth.reduce(0) { $0 + $1.completedSets },
                reps: inMonth.reduce(0) { $0 + $1.completedReps }
            )
        }

        func values(of month: Date) -> [String: (name: String, symbol: String, isDuration: Bool, value: Int)] {
            var found: [String: (name: String, symbol: String, isDuration: Bool, value: Int)] = [:]

            for session in sessions
            where calendar.isDate(session.startedAt, equalTo: month, toGranularity: .month) {
                for entry in session.entries {
                    let isDuration = entry.reps == 0 && entry.seconds > 0
                    let value = isDuration ? entry.seconds : entry.reps
                    let existing = found[entry.exerciseID]

                    found[entry.exerciseID] = (
                        name: existing?.name ?? entry.name,
                        symbol: existing?.symbol ?? entry.symbol,
                        isDuration: existing?.isDuration ?? isDuration,
                        value: (existing?.value ?? 0) + value
                    )
                }
            }

            return found
        }

        let firstValues = values(of: first)
        let secondValues = values(of: second)

        let growth = firstValues
            .compactMap { exerciseID, from -> MonthExerciseGrowth? in
                guard let to = secondValues[exerciseID] else { return nil }

                let item = MonthExerciseGrowth(
                    exerciseID: exerciseID,
                    name: to.name,
                    symbol: to.symbol,
                    isDuration: to.isDuration,
                    fromValue: from.value,
                    toValue: to.value
                )

                return item.change > 0 ? item : nil
            }
            .sorted { firstItem, secondItem in
                if firstItem.change != secondItem.change { return firstItem.change > secondItem.change }
                return firstItem.name.localizedCaseInsensitiveCompare(secondItem.name) == .orderedAscending
            }
            .prefix(3)

        return MonthComparison(
            first: totals(of: first),
            second: totals(of: second),
            growth: Array(growth)
        )
    }
}
