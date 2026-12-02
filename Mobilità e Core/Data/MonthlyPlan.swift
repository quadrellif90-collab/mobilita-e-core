//
//  MonthlyPlan.swift
//  Mobilità e Core
//
//  Il piano di quattro settimane: le schede di ogni settimana e a che punto sei.
//

import Foundation

/// Il piano salvato: quattro settimane di schede e la settimana in corso.
struct MonthlyPlan: Codable {
    var startDate: Date
    var currentWeek: Int
    /// Una mappa per settimana: giorno della settimana → identificativo della scheda.
    var weeks: [[String: String]]

    static let key = "monthlyPlan"

    /// La settimana in corso, dentro i limiti del piano.
    var weekNumber: Int {
        min(max(1, currentWeek), max(1, weeks.count))
    }

    var isLastWeek: Bool {
        weekNumber >= weeks.count
    }

    /// La quarta settimana è quella di scarico.
    var isDeloadWeek: Bool {
        isLastWeek
    }

    /// Il programma settimanale della settimana indicata, da 1 a 4.
    func program(forWeek week: Int) -> [Int: UUID] {
        guard weeks.indices.contains(week - 1) else { return [:] }

        var program: [Int: UUID] = [:]
        for (day, value) in weeks[week - 1] {
            guard let index = Int(day), let uid = UUID(uuidString: value) else { continue }
            program[index] = uid
        }
        return program
    }

    var currentProgram: [Int: UUID] {
        program(forWeek: weekNumber)
    }

    /// La settimana dopo, senza superare l'ultima.
    func advanced() -> MonthlyPlan {
        var copy = self
        copy.currentWeek = min(weeks.count, weekNumber + 1)
        return copy
    }

    /// La settimana prima, senza scendere sotto la prima.
    func rewound() -> MonthlyPlan {
        var copy = self
        copy.currentWeek = max(1, weekNumber - 1)
        return copy
    }

    static func make(from weeks: [PlanWeek], startDate: Date = Date()) -> MonthlyPlan {
        let stored = weeks.map { week in
            var raw: [String: String] = [:]
            for day in week.days {
                raw["\(day.index)"] = day.workout.uid.uuidString
            }
            return raw
        }

        return MonthlyPlan(startDate: startDate, currentWeek: 1, weeks: stored)
    }

    static func load() -> MonthlyPlan? {
        guard
            let data = UserDefaults.standard.data(forKey: key),
            let plan = try? JSONDecoder().decode(MonthlyPlan.self, from: data)
        else { return nil }

        return plan
    }

    func save() {
        guard let data = try? JSONEncoder().encode(self) else { return }
        UserDefaults.standard.set(data, forKey: MonthlyPlan.key)
    }

    static func clear() {
        UserDefaults.standard.removeObject(forKey: key)
    }
}
