//
//  ContentView.swift
//  Mobilità e Core
//

import SwiftData
import SwiftUI

struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.scenePhase) private var scenePhase
    @Query private var sessions: [WorkoutSession]
    @State private var didBootstrap = false
    @State private var showOnboarding = false
    @AppStorage(TodayWidgetStore.openTodayKey) private var openTodayRequest = false
    @AppStorage(QuickActions.requestKey) private var toolRequest = ""
    @AppStorage(Profile.onboardingKey) private var didCompleteOnboarding = false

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
        .fullScreenCover(isPresented: $showOnboarding) {
            OnboardingView()
        }
        .onOpenURL { url in
            guard url.scheme?.lowercased() == TodayWidgetStore.urlScheme else { return }

            switch url.host?.lowercased() {
            case QuickActions.free, QuickActions.timer, QuickActions.breathing:
                toolRequest = url.host?.lowercased() ?? ""
            default:
                NotificationCenter.default.post(name: .openTodayWorkout, object: nil)
            }
        }
        .onAppear {
            guard !didBootstrap else { return }
            didBootstrap = true
            LibraryImporter.bootstrap(context: modelContext)
            LibraryImporter.deduplicate(context: modelContext)
            openRequestedToday()
            // Le dimostrazioni di tutti gli esercizi arrivano da sole, al primo
            // avvio: poi il giro si ripete una volta al mese.
            Task { await DemoSync.runIfNeeded(context: modelContext) }
            // Il primo avvio si vede solo su un telefono ancora senza dati:
            // chi aggiorna da una build vecchia non perde il programma.
            showOnboarding = !didCompleteOnboarding
                && WeeklyProgram.load().isEmpty
                && sessions.isEmpty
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
