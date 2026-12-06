//
//  WeekRecap.swift
//  Mobilità e Core
//
//  Il riepilogo della settimana: minuti, giorni, distretti, fastidio e aderenza.
//

import Foundation

/// Il riepilogo di una settimana: cosa hai fatto, dove, con quanto fastidio e
/// quanto ti sei avvicinato agli obiettivi. Si calcola dalle sessioni salvate.
struct WeekRecap {
    /// Il lunedì della settimana.
    let start: Date
    /// Le sessioni della settimana, dalla più vecchia.
    let sessions: [WorkoutSession]
    /// I minuti della settimana prima, per il confronto.
    let previousMinutes: Int
    /// I giorni allenati, da lunedì a domenica.
    let activeDays: [Bool]
    /// I distretti più lavorati, dal più alto, con i minuti.
    let districts: [(district: MuscleDistrict, minutes: Int)]
    /// Il fastidio medio segnato, quando c'è.
    let painAverage: Double?
    /// Il distretto con il fastidio più alto.
    let painDistrict: MuscleDistrict?
    /// L'obiettivo di sessioni e di minuti della settimana.
    let sessionGoal: Int
    let minuteGoal: Int

    var minutes: Int {
        sessions.reduce(0) { $0 + $1.durationSeconds } / 60
    }

    var sets: Int {
        sessions.reduce(0) { $0 + $1.completedSets }
    }

    var activeDayCount: Int {
        activeDays.filter { $0 }.count
    }

    /// I minuti in più o in meno rispetto alla settimana prima.
    var minutesChange: Int {
        minutes - previousMinutes
    }

    /// "12 min in più", "8 min in meno" oppure "come la settimana prima".
    var changeText: String {
        switch minutesChange {
        case 0: return "come la settimana prima"
        case let value where value > 0: return "\(value) min in più della settimana prima"
        default: return "\(abs(minutesChange)) min in meno della settimana prima"
        }
    }

    /// La parte dell'obiettivo di minuti, da 0 a 1.
    var minuteProgress: Double {
        guard minuteGoal > 0 else { return 0 }
        return min(1, Double(minutes) / Double(minuteGoal))
    }

    /// La parte dell'obiettivo di sessioni, da 0 a 1.
    var sessionProgress: Double {
        guard sessionGoal > 0 else { return 0 }
        return min(1, Double(sessions.count) / Double(sessionGoal))
    }

    var isGoalMet: Bool {
        sessions.count >= sessionGoal || minutes >= minuteGoal
    }

    /// Il titolo del riepilogo: cosa dice la settimana in una riga.
    var verdict: String {
        if sessions.isEmpty {
            return "Settimana di riposo"
        }

        if isGoalMet {
            return "Obiettivo della settimana raggiunto"
        }

        if activeDayCount >= 2 {
            return "Settimana avviata"
        }

        return "Una sola seduta"
    }

    /// Il consiglio per la settimana dopo, in una frase.
    var advice: String {
        if sessions.isEmpty {
            return "Una seduta di dieci minuti basta per ricominciare: routine di oggi, in Schede."
        }

        if let painAverage, painAverage >= 6, let painDistrict {
            return "Il fastidio su \(painDistrict.title.lowercased()) è alto: la prossima settimana meglio recupero e mobilità dolce."
        }

        if isGoalMet {
            return "Obiettivo raggiunto: la prossima settimana puoi salire di poco, oppure tenere questo ritmo."
        }

        if minutes < minuteGoal {
            return "Mancano \(minuteGoal - minutes) minuti all'obiettivo: una seduta in più chiude la settimana."
        }

        return "Una sessione in più e l'obiettivo delle sessioni è fatto."
    }

    /// Il riepilogo da condividere come testo.
    var shareText: String {
        var lines = [
            "La settimana dal \(start.formatted(.dateTime.day().month(.wide)))",
            "",
            "\(sessions.count) sedute · \(minutes) minuti · \(sets) serie · \(activeDayCount) giorni",
            changeText.capitalized
        ]

        if let first = districts.first {
            lines.append("Più lavorato: \(first.district.title.lowercased()) (\(first.minutes) min)")
        }

        if let painAverage, let painDistrict {
            lines.append("Fastidio medio \(PainScale.text(painAverage)) su 10, su \(painDistrict.title.lowercased())")
        }

        lines.append("")
        lines.append(verdict + ": " + advice)
        return lines.joined(separator: "\n")
    }
}

enum WeekRecapPlanner {
    /// Il lunedì della settimana di oggi, o di quella scelta.
    static var calendar: Calendar {
        var calendar = Calendar.current
        calendar.firstWeekday = 2
        return calendar
    }

    static func recap(
        sessions: [WorkoutSession],
        exercises: [Exercise],
        weekOffset: Int = 0,
        sessionGoal: Int,
        minuteGoal: Int,
        now: Date = Date()
    ) -> WeekRecap {
        let week = interval(offset: weekOffset, now: now)
        let current = sessions.filter { week.contains($0.startedAt) }
        let previous = sessions.filter {
            interval(offset: weekOffset - 1, now: now).contains($0.startedAt)
        }

        let previousMinutes = previous.reduce(0) { $0 + $1.durationSeconds } / 60

        return WeekRecap(
            start: week.start,
            sessions: current.sorted { $0.startedAt < $1.startedAt },
            previousMinutes: previousMinutes,
            activeDays: activeDays(sessions: current, interval: week),
            districts: districts(sessions: current, exercises: exercises),
            painAverage: painAverage(sessions: current),
            painDistrict: painDistrict(sessions: current),
            sessionGoal: sessionGoal,
            minuteGoal: minuteGoal
        )
    }

    static func interval(offset: Int, now: Date = Date()) -> DateInterval {
        let current = calendar.dateInterval(of: .weekOfYear, for: now)
            ?? DateInterval(start: now, duration: 7 * 24 * 3600)

        guard let start = calendar.date(byAdding: .weekOfYear, value: offset, to: current.start) else {
            return current
        }

        return calendar.dateInterval(of: .weekOfYear, for: start) ?? current
    }

    /// I sette giorni della settimana, da lunedì a domenica.
    private static func activeDays(sessions: [WorkoutSession], interval: DateInterval) -> [Bool] {
        let days = sessions.map { calendar.startOfDay(for: $0.startedAt) }

        return (0..<7).map { index in
            guard let day = calendar.date(byAdding: .day, value: index, to: interval.start) else {
                return false
            }
            return days.contains(calendar.startOfDay(for: day))
        }
    }

    /// I distretti lavorati, ordinati per minuti.
    private static func districts(
        sessions: [WorkoutSession],
        exercises: [Exercise]
    ) -> [(district: MuscleDistrict, minutes: Int)] {
        var lookup: [String: MuscleDistrict] = [:]
        for exercise in exercises {
            lookup[exercise.uid] = exercise.district
        }

        var totals: [MuscleDistrict: Int] = [:]

        for session in sessions {
            for entry in session.entries {
                guard let district = lookup[entry.exerciseID] else { continue }
                totals[district, default: 0] += max(0, entry.seconds) / 60
            }
        }

        return totals
            .filter { $0.value > 0 }
            .map { (district: $0.key, minutes: $0.value) }
            .sorted { first, second in
                if first.minutes != second.minutes { return first.minutes > second.minutes }
                return first.district.title < second.district.title
            }
    }

    private static func painAverage(sessions: [WorkoutSession]) -> Double? {
        let levels = sessions.flatMap { session in
            session.painEntries.filter { $0.level > 0 }.map(\.level)
        }

        guard !levels.isEmpty else { return nil }
        return Double(levels.reduce(0, +)) / Double(levels.count)
    }

    private static func painDistrict(sessions: [WorkoutSession]) -> MuscleDistrict? {
        var strongest: (district: MuscleDistrict, level: Int)?

        for session in sessions {
            for entry in session.painEntries where entry.level > 0 {
                if entry.level > (strongest?.level ?? 0) {
                    strongest = (entry.district, entry.level)
                }
            }
        }

        return strongest?.district
    }
}
