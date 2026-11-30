//
//  WorkoutReminders.swift
//  Mobilità e Core
//

import Foundation
import UserNotifications

enum ReminderDay: Int, CaseIterable, Identifiable {
    case monday, tuesday, wednesday, thursday, friday, saturday, sunday

    var id: Int { rawValue }

    var initial: String {
        switch self {
        case .monday: return "L"
        case .tuesday: return "M"
        case .wednesday: return "M"
        case .thursday: return "G"
        case .friday: return "V"
        case .saturday: return "S"
        case .sunday: return "D"
        }
    }

    var shortName: String {
        switch self {
        case .monday: return "Lun"
        case .tuesday: return "Mar"
        case .wednesday: return "Mer"
        case .thursday: return "Gio"
        case .friday: return "Ven"
        case .saturday: return "Sab"
        case .sunday: return "Dom"
        }
    }

    var name: String {
        switch self {
        case .monday: return "lunedì"
        case .tuesday: return "martedì"
        case .wednesday: return "mercoledì"
        case .thursday: return "giovedì"
        case .friday: return "venerdì"
        case .saturday: return "sabato"
        case .sunday: return "domenica"
        }
    }

    /// Componente weekday del calendario gregoriano (1 = domenica).
    var calendarWeekday: Int {
        self == .sunday ? 1 : rawValue + 2
    }
}

/// Promemoria settimanali come notifiche locali: nessun server.
enum WorkoutReminders {
    private static let identifierPrefix = "workout-reminder"

    static var identifiers: [String] {
        (0..<7).map { "\(identifierPrefix)-\($0)" }
    }

    static func status() async -> UNAuthorizationStatus {
        await UNUserNotificationCenter.current().notificationSettings().authorizationStatus
    }

    @discardableResult
    static func requestAuthorization() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])) ?? false
    }

    /// Cancella i promemoria esistenti e li ricrea secondo le impostazioni.
    static func apply(enabled: Bool, daysMask: Int, hour: Int, minute: Int) async {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: identifiers)

        guard enabled, daysMask != 0 else { return }

        var currentStatus = await status()
        if currentStatus == .notDetermined {
            await requestAuthorization()
            currentStatus = await status()
        }
        guard currentStatus == .authorized || currentStatus == .provisional else { return }

        for day in ReminderDay.allCases where daysMask & (1 << day.rawValue) != 0 {
            let content = UNMutableNotificationContent()
            content.title = "È ora di allenarti"
            content.body = "La tua sessione ti aspetta: apri Mobilità e Core."
            content.sound = .default

            var components = DateComponents()
            components.weekday = day.calendarWeekday
            components.hour = min(23, max(0, hour))
            components.minute = min(59, max(0, minute))

            let request = UNNotificationRequest(
                identifier: "\(identifierPrefix)-\(day.rawValue)",
                content: content,
                trigger: UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
            )
            try? await center.add(request)
        }
    }

    static func clear() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: identifiers)
    }
}
