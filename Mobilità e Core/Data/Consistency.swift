//
//  Consistency.swift
//  Mobilità e Core
//
//  La costanza: giorni di fila, record e i dodici mesi in quadratini.
//

import Foundation

/// Un giorno della mappa: quanti minuti e quanto è pieno il quadratino.
struct ConsistencyDay: Identifiable, Hashable {
    let id: String
    let date: Date
    let minutes: Int

    /// Da 0 (nessuna sessione) a 4 (molto), come i quadratini di GitHub.
    var level: Int {
        switch minutes {
        case 0: return 0
        case 1...9: return 1
        case 10...19: return 2
        case 20...34: return 3
        default: return 4
        }
    }
}

/// Una colonna della mappa: una settimana da lunedì a domenica.
struct ConsistencyWeek: Identifiable, Hashable {
    let id: String
    /// L'etichetta del mese, sulla prima settimana del mese.
    let month: String?
    let days: [ConsistencyDay?]
}

/// La costanza: giorni di fila, record e la mappa degli ultimi dodici mesi.
enum Consistency {

    /// La serie di giorni di fila con almeno una sessione, fino a oggi o a ieri.
    static func streak(sessions: [WorkoutSession], now: Date = Date()) -> Int {
        let calendar = Calendar.current
        let days = activeDays(sessions: sessions)

        var start = calendar.startOfDay(for: now)
        if !days.contains(start) {
            guard let yesterday = calendar.date(byAdding: .day, value: -1, to: start),
                  days.contains(yesterday) else { return 0 }
            start = yesterday
        }

        var count = 0
        var cursor: Date? = start

        while let day = cursor, days.contains(day) {
            count += 1
            cursor = calendar.date(byAdding: .day, value: -1, to: day)
        }

        return count
    }

    /// La serie più lunga di giorni di fila.
    static func bestStreak(sessions: [WorkoutSession]) -> Int {
        let calendar = Calendar.current
        let days = activeDays(sessions: sessions).sorted()

        var best = 0
        var current = 0
        var previous: Date?

        for day in days {
            if let last = previous,
               let next = calendar.date(byAdding: .day, value: 1, to: last),
               calendar.isDate(next, inSameDayAs: day) {
                current += 1
            } else {
                current = 1
            }

            best = max(best, current)
            previous = day
        }

        return best
    }

    /// I giorni allenati degli ultimi dodici mesi, in colonne da lunedì a domenica.
    static func weeks(sessions: [WorkoutSession], now: Date = Date()) -> [ConsistencyWeek] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: now)
        guard let first = calendar.date(byAdding: .day, value: -364, to: today) else { return [] }

        let minutes = minutesByDay(sessions: sessions, calendar: calendar)

        // La prima colonna comincia di lunedì.
        let weekday = calendar.component(.weekday, from: first)
        guard let start = calendar.date(byAdding: .day, value: -((weekday + 5) % 7), to: first) else {
            return []
        }

        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "it_IT")
        formatter.dateFormat = "MMM"

        var result: [ConsistencyWeek] = []
        var day = start
        var lastMonth = ""

        while day <= today {
            var column: [ConsistencyDay?] = []
            var month: String?

            for _ in 0..<7 {
                if day < first || day > today {
                    column.append(nil)
                } else {
                    let identifier = key(for: day, calendar: calendar)
                    column.append(
                        ConsistencyDay(
                            id: identifier,
                            date: day,
                            minutes: minutes[identifier] ?? 0
                        )
                    )

                    let name = formatter.string(from: day)
                    if name != lastMonth {
                        month = name
                        lastMonth = name
                    }
                }

                guard let next = calendar.date(byAdding: .day, value: 1, to: day) else { break }
                day = next
            }

            result.append(
                ConsistencyWeek(
                    id: key(for: day, calendar: calendar),
                    month: month,
                    days: column
                )
            )
        }

        return result
    }

    /// I minuti allenati in ogni giorno, letti dall'inizio delle sessioni.
    static func minutesByDay(sessions: [WorkoutSession], calendar: Calendar = .current) -> [String: Int] {
        var minutes: [String: Int] = [:]

        for session in sessions {
            let identifier = key(for: session.startedAt, calendar: calendar)
            minutes[identifier, default: 0] += max(0, session.durationSeconds) / 60
        }

        return minutes
    }

    /// I giorni con almeno una sessione.
    static func activeDays(sessions: [WorkoutSession]) -> Set<Date> {
        let calendar = Calendar.current
        return Set(sessions.map { calendar.startOfDay(for: $0.startedAt) })
    }

    /// Il testo da condividere con la costanza.
    static func summary(sessions: [WorkoutSession], now: Date = Date()) -> String {
        let current = streak(sessions: sessions, now: now)
        let best = bestStreak(sessions: sessions)
        let days = activeDays(sessions: sessions).count

        return "La mia costanza: \(current) giorni di fila, record \(best), \(days) giorni allenati in tutto."
    }

    /// La chiave di un giorno: anno, mese e giorno.
    static func key(for date: Date, calendar: Calendar = .current) -> String {
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
    }
}
