//
//  ContentView.swift
//  Mobilità e Core
//

import SwiftData
import SwiftUI

struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.scenePhase) private var scenePhase
    @State private var didBootstrap = false

    var body: some View {
        TabView {
            WorkoutsView()
                .tabItem {
                    Label("Schede", systemImage: "square.stack.3d.up.fill")
                }
            LibraryView()
                .tabItem {
                    Label("Libreria", systemImage: "books.vertical.fill")
                }
            HistoryView()
                .tabItem {
                    Label("Storico", systemImage: "clock.arrow.circlepath")
                }
        }
        .tint(Palette.accent)
        .onOpenURL { url in
            guard url.scheme?.lowercased() == TodayWidgetStore.urlScheme else { return }
            NotificationCenter.default.post(name: .openTodayWorkout, object: nil)
        }
        .onAppear {
            guard !didBootstrap else { return }
            didBootstrap = true
            LibraryImporter.bootstrap(context: modelContext)
            LibraryImporter.deduplicate(context: modelContext)
        }
        .onChange(of: scenePhase) { _, phase in
            guard phase == .active else { return }
            LibraryImporter.deduplicate(context: modelContext)
        }
    }
}

#Preview {
    ContentView()
        .modelContainer(
            for: [
                Exercise.self,
                Workout.self,
                WorkoutSession.self,
                ProgressPhoto.self,
                BodyMeasurement.self
            ],
            inMemory: true
        )
}
