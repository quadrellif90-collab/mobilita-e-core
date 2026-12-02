//
//  OpenTodayIntent.swift
//  Mobilità e Core
//

import AppIntents
import Foundation

/// «Avvia la scheda di oggi»: apre l'app e il player sulla scheda del giorno.
struct OpenTodayIntent: AppIntent {
    static var title: LocalizedStringResource = "Avvia la scheda di oggi"

    static var description = IntentDescription(
        "Apre il player sulla scheda di oggi del programma settimanale."
    )

    static var openAppWhenRun: Bool { true }

    func perform() async throws -> some IntentResult {
        UserDefaults.standard.set(true, forKey: TodayWidgetStore.openTodayKey)
        return .result()
    }
}

/// I comandi rapidi dell'app, per Siri e per l'app Comandi.
struct MobilitàShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: OpenTodayIntent(),
            phrases: [
                "Avvia la scheda di oggi con \(.applicationName)",
                "Inizia l'allenamento di oggi con \(.applicationName)"
            ],
            shortTitle: "Scheda di oggi",
            systemImageName: "figure.flexibility"
        )
    }
}
