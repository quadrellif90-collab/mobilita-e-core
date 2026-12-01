//
//  ProgramReminders.swift
//  Mobilità e Core
//

import Foundation
import UserNotifications

/// Un promemoria locale per ogni giorno del programma con una scheda.
enum ProgramReminders {
    static let enabledKey = "programReminderEnabled"
    static let hourKey = "programReminderHour"
    static let minuteKey = "programReminderMinute"

    private static let identifierPrefix = "programReminder"

    static var isEnabled: Bool {
        UserDefaults.standard.bool(forKey: enabledKey)
    }

    static var hour: Int {
        UserDefaults.standard.object(forKey: hourKey) as? Int ?? 18
    }

    static var minute: Int {
        UserDefaults.standard.object(forKey: minuteKey) as? Int ?? 30
    }

    /// Riscrive gli avvisi: uno per ogni giorno con una scheda, nessuno nei giorni di riposo.
    static func schedule(workouts: [Workout], program: [Int: UUID]) async {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: identifiers)

        guard isEnabled else { return }
        guard await isAuthorized(center) else { return }

        for day in ProgramDay.allCases {
            guard
                let uid = program[day.rawValue],
                let workout = workouts.first(where: { $0.uid == uid })
            else { continue }

            let content = UNMutableNotificationContent()
            content.title = "Oggi: \(workout.title) · \(workout.estimatedMinutes) min"
            content.body = "Apri Mobilità e Core e inizia quando vuoi."
            content.sound = .default

            var components = DateComponents()
            components.hour = hour
            components.minute = minute
            components.weekday = weekdayNumber(for: day)

            let request = UNNotificationRequest(
                identifier: "\(identifierPrefix)-\(day.rawValue)",
                content: content,
                trigger: UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
            )

            try? await center.add(request)
        }
    }

    /// Toglie gli avvisi dai giorni che non hanno più una scheda.
    static func refresh(workouts: [Workout], program: [Int: UUID]) async {
        await schedule(workouts: workouts, program: program)
    }

    private static var identifiers: [String] {
        ProgramDay.allCases.map { "\(identifierPrefix)-\($0.rawValue)" }
    }

    /// Lunedì 2 … domenica 1, come conta Calendar.
    private static func weekdayNumber(for day: ProgramDay) -> Int {
        day == .domenica ? 1 : day.rawValue + 2
    }

    private static func isAuthorized(_ center: UNUserNotificationCenter) async -> Bool {
        let settings = await center.notificationSettings()

        switch settings.authorizationStatus {
        case .authorized, .provisional, .ephemeral:
            return true
        case .notDetermined:
            return (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
        default:
            return false
        }
    }
}
