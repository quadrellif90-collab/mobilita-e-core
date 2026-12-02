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
    @AppStorage(TodayWidgetStore.openTodayKey) private var openTodayRequest = false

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
            openRequestedToday()
        }
        .onChange(of: openTodayRequest) { _, open in
            guard open else { return }
            openRequestedToday()
        }
        .onChange(of: scenePhase) { _, phase in
            guard phase == .active else { return }
            LibraryImporter.deduplicate(context: modelContext)
        }
    }

    /// Apre il player sulla scheda di oggi, chiesto da Siri o dai comandi rapidi.
    private func openRequestedToday() {
        guard openTodayRequest else { return }
        openTodayRequest = false
        NotificationCenter.default.post(name: .openTodayWorkout, object: nil)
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
