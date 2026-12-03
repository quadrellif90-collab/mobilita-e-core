//
//  TodayWidgetStore.swift
//  Mobilità e Core
//

import Foundation
import WidgetKit

/// L'archivio condiviso con il widget della scheda di oggi.
enum TodayWidgetStore {
    static let suiteName = "group.com.organizationName.Mobilit--e-Core.shared"
    static let urlScheme = "mobilitacore"

    /// La richiesta di aprire il player sulla scheda di oggi, scritta dai comandi rapidi.
    static let openTodayKey = "openTodayRequest"

    /// Scrive nel widget la scheda di oggi del programma settimanale.
    static func update(workouts: [Workout], program: [Int: UUID], sessions: [WorkoutSession]) {
        guard let defaults = UserDefaults(suiteName: suiteName) else { return }

        let uid = program[WeeklyProgram.todayIndex()]
        let workout = uid.flatMap { current in
            workouts.first { $0.uid == current }
        }

        defaults.set(workout?.title ?? "", forKey: "todayTitle")
        defaults.set(workout?.estimatedMinutes ?? 0, forKey: "todayMinutes")
        defaults.set(workout == nil, forKey: "todayRest")
        defaults.set(nextDay(program: program, workouts: workouts), forKey: "todayNextDay")
        defaults.set(DeloadWeek.isDue(sessions: sessions), forKey: "todayDeload")

        WidgetCenter.shared.reloadAllTimelines()
    }

    /// Scrive nel widget del recupero il punteggio e il consiglio di oggi.
    static func updateReadiness(score: Int, title: String) {
        guard let defaults = UserDefaults(suiteName: suiteName) else { return }

        defaults.set(score, forKey: "readinessScore")
        defaults.set(title, forKey: "readinessTitle")
        defaults.set(Date().timeIntervalSince1970, forKey: "readinessAt")

        WidgetCenter.shared.reloadAllTimelines()
    }

    /// Prende il comando lasciato dai pulsanti della Live Activity, se c'è.
    static func takeCommand() -> String? {
        guard let defaults = UserDefaults(suiteName: suiteName) else { return nil }
        guard let command = defaults.string(forKey: "activityCommand") else { return nil }

        defaults.removeObject(forKey: "activityCommand")
        return command
    }

    /// "Martedì": il primo giorno con una scheda dopo oggi.
    private static func nextDay(program: [Int: UUID], workouts: [Workout]) -> String {
        let today = WeeklyProgram.todayIndex()

        for offset in 1...7 {
            let index = (today + offset) % 7
            guard let uid = program[index] else { continue }
            guard workouts.contains(where: { $0.uid == uid }) else { continue }
            return ProgramDay(rawValue: index)?.name ?? ""
        }

        return ""
    }
}

extension Notification.Name {
    /// Il tocco sul widget: apri il player sulla scheda di oggi.
    static let openTodayWorkout = Notification.Name("openTodayWorkout")
}
