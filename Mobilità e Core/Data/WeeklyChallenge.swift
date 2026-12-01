//
//  WeeklyChallenge.swift
//  Mobilità e Core
//

import Foundation

struct WeeklyChallenge: Codable, Identifiable, Hashable {
    enum Kind: String, Codable {
        case minutes, sessions

        /// "minuti" oppure "sessioni"
        var unit: String {
            switch self {
            case .minutes: return "minuti"
            case .sessions: return "sessioni"
            }
        }

        var singular: String {
            switch self {
            case .minutes: return "minuto"
            case .sessions: return "sessione"
            }
        }
    }

    var id: UUID
    var weekStart: Date
    var kind: Kind
    var target: Int
    var baseline: Int
}

/// Sfida calcolata sulle ultime quattro settimane, salvata sul dispositivo.
enum ChallengePlanner {
    static var calendar: Calendar {
        var calendar = Calendar.current
        calendar.firstWeekday = 2
        return calendar
    }

    static func weekInterval(offset: Int) -> DateInterval? {
        guard
            let currentStart = calendar.dateInterval(of: .weekOfYear, for: Date())?.start,
            let start = calendar.date(byAdding: .weekOfYear, value: offset, to: currentStart)
        else { return nil }

        return calendar.dateInterval(of: .weekOfYear, for: start)
    }

    static func value(kind: WeeklyChallenge.Kind, sessions: [WorkoutSession]) -> Int {
        switch kind {
        case .minutes: return sessions.reduce(0) { $0 + $1.durationSeconds } / 60
        case .sessions: return sessions.count
        }
    }

    /// +10% sui minuti dell'ultimo periodo, oppure una sessione in più.
    static func proposal(sessions: [WorkoutSession]) -> (kind: WeeklyChallenge.Kind, target: Int, baseline: Int)? {
        let weeks = (-4...(-1)).compactMap { offset -> (minutes: Int, sessions: Int)? in
            guard let interval = weekInterval(offset: offset) else { return nil }
            let matching = sessions.filter { interval.contains($0.startedAt) }
            return (matching.reduce(0) { $0 + $1.durationSeconds } / 60, matching.count)
        }

        let minuteValues = weeks.map(\.minutes).filter { $0 > 0 }
        let sessionValues = weeks.map(\.sessions).filter { $0 > 0 }

        if !minuteValues.isEmpty {
            let baseline = minuteValues.reduce(0, +) / minuteValues.count
            return (.minutes, max(10, Int((Double(baseline) * 1.1).rounded())), baseline)
        }

        if !sessionValues.isEmpty {
            let baseline = sessionValues.reduce(0, +) / sessionValues.count
            return (.sessions, baseline + 1, baseline)
        }

        return nil
    }

    static func result(for challenge: WeeklyChallenge, sessions: [WorkoutSession]) -> Int {
        guard let interval = calendar.dateInterval(of: .weekOfYear, for: challenge.weekStart) else {
            return 0
        }
        return value(kind: challenge.kind, sessions: sessions.filter { interval.contains($0.startedAt) })
    }

    /// Domenica alle 23:59 della settimana della sfida.
    static func deadline(for weekStart: Date) -> Date? {
        guard let sunday = calendar.date(byAdding: .day, value: 6, to: weekStart) else { return nil }

        var components = calendar.dateComponents([.year, .month, .day], from: sunday)
        components.hour = 23
        components.minute = 59
        return calendar.date(from: components)
    }
}

enum ChallengeStore {
    private static let challengesKey = "weeklyChallengeRecords"
    private static let ignoredKey = "weeklyChallengeIgnoredWeek"

    static func load() -> [WeeklyChallenge] {
        guard
            let data = UserDefaults.standard.data(forKey: challengesKey),
            let records = try? JSONDecoder().decode([WeeklyChallenge].self, from: data)
        else { return [] }

        return records
    }

    static func save(_ records: [WeeklyChallenge]) {
        guard let data = try? JSONEncoder().encode(records) else { return }
        UserDefaults.standard.set(data, forKey: challengesKey)
    }

    static func accept(_ challenge: WeeklyChallenge) {
        var records = load()
        records.removeAll { ChallengePlanner.calendar.isDate($0.weekStart, inSameDayAs: challenge.weekStart) }
        records.append(challenge)
        save(records)
        UserDefaults.standard.removeObject(forKey: ignoredKey)
    }

    static func cancel(_ challenge: WeeklyChallenge) {
        var records = load()
        records.removeAll { $0.id == challenge.id }
        save(records)
    }

    static var ignoredWeekStart: Date? {
        get { UserDefaults.standard.object(forKey: ignoredKey) as? Date }
        set {
            if let newValue {
                UserDefaults.standard.set(newValue, forKey: ignoredKey)
            } else {
                UserDefaults.standard.removeObject(forKey: ignoredKey)
            }
        }
    }
}
