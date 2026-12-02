//
//  Statistics.swift
//  Mobilità e Core
//

import Foundation

struct PeriodPoint: Identifiable {
    let id: String
    let label: String
    let minutes: Int
    let sets: Int
    let reps: Int
}

enum StatisticMetric: String, CaseIterable, Identifiable {
    case minutes, sets, reps

    var id: String { rawValue }

    var title: String {
        switch self {
        case .minutes: return "Minuti"
        case .sets: return "Serie"
        case .reps: return "Ripetizioni"
        }
    }

    var shortTitle: String {
        switch self {
        case .minutes: return "min"
        case .sets: return "serie"
        case .reps: return "rip"
        }
    }

    func value(minutes: Int, sets: Int, reps: Int) -> Int {
        switch self {
        case .minutes: return minutes
        case .sets: return sets
        case .reps: return reps
        }
    }

    func value(_ point: PeriodPoint) -> Int {
        value(minutes: point.minutes, sets: point.sets, reps: point.reps)
    }
}

struct DistrictStat: Identifiable {
    let district: MuscleDistrict
    let seconds: Int
    var id: String { district.rawValue }
}

struct GoalStat: Identifiable {
    let goal: TrainingGoal
    let minutes: Int
    let sessions: Int
    var id: String { goal.rawValue }
}

enum TrainingStatistics {

    // MARK: - Periodi

    static func weeklyPoints(sessions: [WorkoutSession], weeks: Int = 8) -> [PeriodPoint] {
        let calendar = Calendar.current
        guard
            let currentStart = calendar.dateInterval(of: .weekOfYear, for: Date())?.start
        else { return [] }

        var points: [PeriodPoint] = []
        for index in stride(from: max(1, weeks) - 1, through: 0, by: -1) {
            guard
                let start = calendar.date(byAdding: .weekOfYear, value: -index, to: currentStart),
                let interval = calendar.dateInterval(of: .weekOfYear, for: start)
            else { continue }

            let matching = sessions.filter { interval.contains($0.startedAt) }
            points.append(
                PeriodPoint(
                    id: "w\(index)",
                    label: start.formatted(.dateTime.day().month(.abbreviated)),
                    minutes: matching.reduce(0) { $0 + $1.durationSeconds } / 60,
                    sets: matching.reduce(0) { $0 + $1.completedSets },
                    reps: matching.reduce(0) { $0 + $1.completedReps }
                )
            )
        }
        return points
    }

    static func monthlyPoints(sessions: [WorkoutSession], months: Int = 6) -> [PeriodPoint] {
        let calendar = Calendar.current
        guard
            let currentStart = calendar.dateInterval(of: .month, for: Date())?.start
        else { return [] }

        var points: [PeriodPoint] = []
        for index in stride(from: max(1, months) - 1, through: 0, by: -1) {
            guard
                let start = calendar.date(byAdding: .month, value: -index, to: currentStart),
                let interval = calendar.dateInterval(of: .month, for: start)
            else { continue }

            let matching = sessions.filter { interval.contains($0.startedAt) }
            points.append(
                PeriodPoint(
                    id: "m\(index)",
                    label: start.formatted(.dateTime.month(.abbreviated)),
                    minutes: matching.reduce(0) { $0 + $1.durationSeconds } / 60,
                    sets: matching.reduce(0) { $0 + $1.completedSets },
                    reps: matching.reduce(0) { $0 + $1.completedReps }
                )
            )
        }
        return points
    }

    static func comparison(sessions: [WorkoutSession], metric: StatisticMetric) -> (current: Int, previous: Int) {
        let calendar = Calendar.current
        guard
            let currentStart = calendar.dateInterval(of: .weekOfYear, for: Date())?.start,
            let previousStart = calendar.date(byAdding: .weekOfYear, value: -1, to: currentStart),
            let previousInterval = calendar.dateInterval(of: .weekOfYear, for: previousStart)
        else { return (0, 0) }

        let current = sessions
            .filter { $0.startedAt >= currentStart }
            .reduce(0) { total, session in
                total + metric.value(
                    minutes: session.durationSeconds / 60,
                    sets: session.completedSets,
                    reps: session.completedReps
                )
            }

        let previous = sessions
            .filter { previousInterval.contains($0.startedAt) }
            .reduce(0) { total, session in
                total + metric.value(
                    minutes: session.durationSeconds / 60,
                    sets: session.completedSets,
                    reps: session.completedReps
                )
            }

        return (current, previous)
    }

    // MARK: - Ripartizioni

    static func districtStats(sessions: [WorkoutSession], exercises: [Exercise]) -> [DistrictStat] {
        var lookup: [String: MuscleDistrict] = [:]
        for exercise in exercises {
            lookup[exercise.uid] = exercise.district
        }

        var totals: [MuscleDistrict: Int] = [:]
        for session in sessions {
            for entry in session.entries {
                guard let district = lookup[entry.exerciseID] else { continue }
                totals[district, default: 0] += entry.seconds
            }
        }

        return totals
            .map { DistrictStat(district: $0.key, seconds: $0.value) }
            .filter { $0.seconds > 0 }
            .sorted { $0.seconds > $1.seconds }
    }

    static func goalStats(sessions: [WorkoutSession]) -> [GoalStat] {
        var totals: [TrainingGoal: (minutes: Int, sessions: Int)] = [:]
        for session in sessions {
            let current = totals[session.goal] ?? (0, 0)
            totals[session.goal] = (current.minutes + session.durationSeconds / 60, current.sessions + 1)
        }

        return totals
            .map { GoalStat(goal: $0.key, minutes: $0.value.minutes, sessions: $0.value.sessions) }
            .sorted { $0.minutes > $1.minutes }
    }

    // MARK: - Esportazione

    static func exportText(sessions: [WorkoutSession]) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "it_IT")
        formatter.dateFormat = "dd/MM/yyyy HH:mm"

        var lines: [String] = []
        lines.append("Mobilità e Core · Sessioni")
        lines.append("Esportato il \(formatter.string(from: Date()))")
        lines.append("Sessioni: \(sessions.count) · Minuti totali: \(sessions.reduce(0) { $0 + $1.durationSeconds } / 60)")
        lines.append("")

        for session in sessions.sorted(by: { $0.startedAt > $1.startedAt }) {
            lines.append("Sessione del \(formatter.string(from: session.startedAt))")
            lines.append("Scheda: \(session.workoutTitle) (\(session.goal.title))")
            lines.append(
                "Durata: \(session.durationSeconds.clockString) · Serie: \(session.completedSets) · Ripetizioni: \(session.completedReps)"
            )

            if session.effort > 0 {
                lines.append("Sforzo: \(session.effort)/10")
            }
            if let district = session.focusDistrict {
                lines.append("Distretto più sollecitato: \(district.title)")
            }
            if !session.note.isEmpty {
                lines.append("Note: \(session.note)")
            }

            if !session.entries.isEmpty {
                lines.append("Esercizi:")
                for entry in session.entries {
                    var line = "  - \(entry.name): \(entry.sets) serie · \(entry.reps) rip · \(entry.seconds) s"
                    if !entry.equipmentSummary.isEmpty {
                        line += " · Attrezzi: \(entry.equipmentSummary)"
                    }
                    if let weight = entry.weightText {
                        line += " · Peso migliore: \(weight)"
                    }
                    lines.append(line)
                }
            } else {
                lines.append("Nessuna serie completata.")
            }

            lines.append("")
        }

        return lines.joined(separator: "\n")
    }

    /// Le stesse sessioni in CSV, una riga per esercizio: per i fogli di calcolo.
    static func exportCSV(sessions: [WorkoutSession]) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "it_IT")
        formatter.dateFormat = "dd/MM/yyyy HH:mm"

        let header = [
            "Data", "Scheda", "Obiettivo", "Distretto", "Durata min",
            "Serie sessione", "Ripetizioni sessione", "Sforzo sessione",
            "Esercizio", "Serie", "Ripetizioni", "Secondi", "Attrezzi", "Peso kg", "Sforzo esercizio"
        ]

        var lines: [String] = [
            header.map { escape($0) }.joined(separator: ";")
        ]

        for session in sessions.sorted(by: { $0.startedAt > $1.startedAt }) {
            let base = [
                formatter.string(from: session.startedAt),
                session.workoutTitle,
                session.goal.title,
                session.focusDistrict?.title ?? "",
                "\(session.durationSeconds / 60)",
                "\(session.completedSets)",
                "\(session.completedReps)",
                session.effort > 0 ? "\(session.effort)" : ""
            ]

            if session.entries.isEmpty {
                let row = base + ["", "", "", "", "", "", ""]
                lines.append(row.map { escape($0) }.joined(separator: ";"))
                continue
            }

            for entry in session.entries {
                let row = base + [
                    entry.name,
                    "\(entry.sets)",
                    "\(entry.reps)",
                    "\(entry.seconds)",
                    entry.equipmentSummary,
                    entry.weightText ?? "",
                    entry.effort.map { "\($0)" } ?? ""
                ]
                lines.append(row.map { escape($0) }.joined(separator: ";"))
            }
        }

        return lines.joined(separator: "\n")
    }

    /// Un campo CSV: fra virgolette quando contiene il separatore o virgolette.
    private static func escape(_ value: String) -> String {
        guard value.contains(";") || value.contains("\"") || value.contains("\n") else {
            return value
        }

        return "\"\(value.replacingOccurrences(of: "\"", with: "\"\""))\""
    }
}
