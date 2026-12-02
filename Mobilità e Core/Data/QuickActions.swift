//
//  QuickActions.swift
//  Mobilità e Core
//
//  Le azioni rapide sull'icona: scheda di oggi, allenamento libero, timer e
//  respiro. La richiesta passa dalle preferenze, così vale anche ad app chiusa.
//

import Foundation
import UIKit

enum QuickActions {
    static let requestKey = "workoutToolRequest"

    static let today = "today"
    static let free = "free"
    static let timer = "timer"
    static let breathing = "breathing"
}

/// Riceve le azioni rapide dell'icona e le lascia a Schede.
final class AppDelegate: NSObject, UIApplicationDelegate {
    func application(
        _ application: UIApplication,
        performActionFor shortcutItem: UIApplicationShortcutItem,
        completionHandler: @escaping (Bool) -> Void
    ) {
        let host = URL(string: shortcutItem.type)?.host?.lowercased() ?? ""

        switch host {
        case QuickActions.free, QuickActions.timer, QuickActions.breathing:
            UserDefaults.standard.set(host, forKey: QuickActions.requestKey)
        default:
            UserDefaults.standard.set(true, forKey: TodayWidgetStore.openTodayKey)
        }

        completionHandler(true)
    }
}
