//
//  DeloadWeek.swift
//  Mobilità e Core
//

import Foundation

/// La settimana di scarico: ogni quarta settimana dalla prima sessione salvata.
enum DeloadWeek {
    /// Ogni quante settimane arriva lo scarico.
    static let cycle = 4

    private static let postponedKey = "deloadPostponedWeek"

    static func weekStart(_ date: Date) -> Date {
        Calendar.current.dateInterval(of: .weekOfYear, for: date)?.start ?? date
    }

    private static func weeks(from start: Date, to end: Date) -> Int {
        let calendar = Calendar.current
        let days = calendar.dateComponents([.day], from: start, to: end).day ?? 0
        return max(0, Int((Double(days) / 7).rounded(.down)))
    }

    /// Vero nella settimana di scarico, salvo che l'avviso sia stato rimandato.
    static func isDue(sessions: [WorkoutSession], now: Date = Date()) -> Bool {
        guard let first = sessions.map(\.startedAt).min() else { return false }

        let calendar = Calendar.current
        let current = weekStart(now)
        let anchor = weekStart(first)
        let index = weeks(from: anchor, to: current)

        if let postponed = postponedWeek() {
            if current < postponed { return false }
            if calendar.isDate(current, inSameDayAs: postponed) { return true }
        }

        guard index >= cycle - 1 else { return false }
        return (index + 1) % cycle == 0
    }

    /// Sposta l'avviso alla settimana dopo.
    static func postpone(now: Date = Date()) {
        let calendar = Calendar.current
        let current = weekStart(now)
        let next = calendar.date(byAdding: .day, value: 7, to: current) ?? current
        UserDefaults.standard.set(weekStart(next), forKey: postponedKey)
    }

    private static func postponedWeek() -> Date? {
        UserDefaults.standard.object(forKey: postponedKey) as? Date
    }
}
