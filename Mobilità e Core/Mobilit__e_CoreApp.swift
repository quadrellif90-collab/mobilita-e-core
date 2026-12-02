//
//  Mobilit__e_CoreApp.swift
//  Mobilità e Core
//

import SwiftData
import SwiftUI

@main
struct Mobilit__e_CoreApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    private let container: ModelContainer

    init() {
        _ = CloudSyncMonitor.shared
        container = CloudSync.makeContainer()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(container)
    }
}
