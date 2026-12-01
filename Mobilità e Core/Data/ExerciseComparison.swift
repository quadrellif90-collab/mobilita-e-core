//
//  ExerciseComparison.swift
//  Mobilità e Core
//

import Foundation

/// Un esercizio del confronto: meglio, totali e ultime esecuzioni.
struct ComparedExercise {
    let exerciseID: String
    let name: String
    let symbol: String
    let isDuration: Bool
    let bestValue: Int
    let totalSets: Int
    let totalReps: Int
    let totalSeconds: Int

    var bestText: String {
        isDuration ? bestValue.clockString : "\(bestValue)"
    }

    var unitText: String {
        isDuration ? "min" : "rip"
    }

    var totalsText: String {
        isDuration
            ? "\(totalSets) serie · \(totalSeconds.clockString)"
            : "\(totalSets) serie · \(totalReps) rip"
    }
}

/// Una volta in cui uno dei due esercizi è stato fatto.
struct ExerciseComparisonPoint: Identifiable {
    let date: Date
    let firstValue: Int
    let secondValue: Int

    var id: Date { date }
}

/// Una volta in cui è stato fatto uno dei due esercizi e l'altro no.
struct ExerciseComparisonOnlyDay: Identifiable {
    let date: Date
    let name: String
    let isFirst: Bool

    var id: Date { date }
}

struct ExerciseComparison {
    let first: ComparedExercise
    let second: ComparedExercise
    let points: [ExerciseComparisonPoint]
    let onlyDays: [ExerciseComparisonOnlyDay]

    var shareText: String {
        var parts: [String] = []
        parts.append("Confronto fra esercizi")
        parts.append(line(first))
        parts.append(line(second))
        parts.append("Ultime otto volte")

        for point in points {
            parts.append("\(ExerciseComparisonBuilder.dayText(point.date)): \(first.name) \(point.firstValue) · \(second.name) \(point.secondValue)")
        }

        return parts.joined(separator: "\n")
    }

    private func line(_ exercise: ComparedExercise) -> String {
        "\(exercise.name): meglio \(exercise.bestText) \(exercise.unitText) · \(exercise.totalsText)"
    }
}

enum ExerciseComparisonBuilder {
    private struct Attempt {
        let date: Date
        let sets: Int
        let reps: Int
        let seconds: Int
        let isDuration: Bool

        var value: Int {
            isDuration ? seconds : reps
        }
    }

    static func make(
        first: Exercise,
        second: Exercise,
        sessions: [WorkoutSession]
    ) -> ExerciseComparison {
        let firstAttempts = attempts(for: first, sessions: sessions)
        let secondAttempts = attempts(for: second, sessions: sessions)

        var days: [Date: (first: Int, second: Int)] = [:]
        for attempt in firstAttempts {
            days[attempt.date, default: (0, 0)].first += attempt.value
        }
        for attempt in secondAttempts {
            days[attempt.date, default: (0, 0)].second += attempt.value
        }

        let points = days.keys
            .sorted()
            .suffix(8)
            .map { date in
                ExerciseComparisonPoint(
                    date: date,
                    firstValue: days[date]?.first ?? 0,
                    secondValue: days[date]?.second ?? 0
                )
            }

        let firstDates = Set(firstAttempts.map(\.date))
        let secondDates = Set(secondAttempts.map(\.date))

        var only: [ExerciseComparisonOnlyDay] = []

        for date in firstDates where !secondDates.contains(date) {
            only.append(ExerciseComparisonOnlyDay(date: date, name: first.name, isFirst: true))
        }
        for date in secondDates where !firstDates.contains(date) {
            only.append(ExerciseComparisonOnlyDay(date: date, name: second.name, isFirst: false))
        }

        let onlyDays = only
            .sorted { $0.date > $1.date }
            .prefix(5)

        return ExerciseComparison(
            first: compared(first, attempts: firstAttempts),
            second: compared(second, attempts: secondAttempts),
            points: Array(points),
            onlyDays: Array(onlyDays)
        )
    }

    private static func compared(_ exercise: Exercise, attempts: [Attempt]) -> ComparedExercise {
        ComparedExercise(
            exerciseID: exercise.uid,
            name: exercise.name,
            symbol: exercise.symbol,
            isDuration: exercise.mode == .durata,
            bestValue: attempts.map(\.value).max() ?? 0,
            totalSets: attempts.reduce(0) { $0 + $1.sets },
            totalReps: attempts.reduce(0) { $0 + $1.reps },
            totalSeconds: attempts.reduce(0) { $0 + $1.seconds }
        )
    }

    private static func attempts(for exercise: Exercise, sessions: [WorkoutSession]) -> [Attempt] {
        var found: [Attempt] = []

        for session in sessions.sorted(by: { $0.startedAt < $1.startedAt }) {
            for entry in session.entries where entry.exerciseID == exercise.uid {
                let isDuration = entry.reps == 0 && entry.seconds > 0

                found.append(
                    Attempt(
                        date: session.startedAt,
                        sets: entry.sets,
                        reps: entry.reps,
                        seconds: entry.seconds,
                        isDuration: isDuration
                    )
                )
            }
        }

        return found
    }

    static func dayText(_ date: Date) -> String {
        date.formatted(.dateTime.day().month(.abbreviated))
    }
}
