//
//  WorkoutsView.swift
//  Mobilità e Core
//

import SwiftData
import SwiftUI
import UniformTypeIdentifiers

struct WorkoutsView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var workouts: [Workout]
    @Query(sort: \WorkoutSession.startedAt, order: .reverse) private var sessions: [WorkoutSession]
    @State private var activeSheet: ActiveSheet?
    @State private var sportFilter: Sport?
    @State private var showImporter = false
    @State private var importError: String?

    private struct ImportPayload: Identifiable {
        let data: Data
        let fileName: String
        var id: String { "\(fileName)-\(data.count)" }
    }

    private enum ActiveSheet: Identifiable {
        case settings
        case newWorkout
        case edit(Workout)
        case freeSession
        case importWorkout(ImportPayload)

        var id: String {
            switch self {
            case .settings: return "settings"
            case .newWorkout: return "new"
            case .edit(let workout): return "edit-\(workout.uid.uuidString)"
            case .freeSession: return "free"
            case .importWorkout(let payload): return "import-\(payload.id)"
            }
        }
    }

    /// Le schede personalizzate in cima, poi le predefinite secondo la sequenza degli obiettivi.
    private var sortedWorkouts: [Workout] {
        workouts.sorted { first, second in
            if first.isPreset != second.isPreset { return !first.isPreset }
            let firstIndex = TrainingGoal.allCases.firstIndex(of: first.goal) ?? TrainingGoal.allCases.count
            let secondIndex = TrainingGoal.allCases.firstIndex(of: second.goal) ?? TrainingGoal.allCases.count
            if firstIndex != secondIndex { return firstIndex < secondIndex }
            return first.title.localizedCaseInsensitiveCompare(second.title) == .orderedAscending
        }
    }

    private var customWorkouts: [Workout] {
        sortedWorkouts.filter { !$0.isPreset }
    }

    private var presetWorkouts: [Workout] {
        let presets = sortedWorkouts.filter { $0.isPreset }
        guard let sportFilter else { return presets }
        return presets.filter { $0.sport == sportFilter }
    }

    private var presetSectionTitle: String {
        if let sportFilter {
            return "Pacchetti per \(sportFilter.title.lowercased())"
        }
        return "Schede predefinite"
    }

    private var weekSessions: [WorkoutSession] {
        let calendar = Calendar.current
        let start = calendar.date(byAdding: .day, value: -6, to: calendar.startOfDay(for: Date())) ?? Date()
        return sessions.filter { $0.startedAt >= start }
    }

    private var weekMinutes: Int {
        weekSessions.reduce(0) { $0 + $1.durationSeconds } / 60
    }

    private var weekSets: Int {
        weekSessions.reduce(0) { $0 + $1.completedSets }
    }

    private var greeting: String {
        let hour = Calendar.current.component(.hour, from: Date())
        switch hour {
        case 5..<13: return "Buongiorno"
        case 13..<18: return "Buon pomeriggio"
        default: return "Buonasera"
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    header
                    freeSessionCard
                    sportFilterRow

                    if sortedWorkouts.isEmpty {
                        EmptyStateView(
                            title: "Nessuna scheda",
                            message: "Le schede predefinite compaiono dopo il primo avvio dell'app.",
                            symbol: "square.stack.3d.up.slash"
                        )
                    } else {
                        if !customWorkouts.isEmpty {
                            sectionLabel("Le tue schede")
                            ForEach(customWorkouts) { workout in
                                card(workout)
                            }
                        }

                        if !presetWorkouts.isEmpty {
                            sectionLabel(presetSectionTitle)
                            ForEach(presetWorkouts) { workout in
                                card(workout)
                            }
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 28)
            }
            .background(Palette.background)
            .navigationTitle("Schede")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Menu {
                        Button {
                            activeSheet = .newWorkout
                        } label: {
                            Label("Nuova scheda", systemImage: "plus")
                        }
                        Button {
                            showImporter = true
                        } label: {
                            Label("Importa scheda", systemImage: "square.and.arrow.down")
                        }
                    } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel("Aggiungi scheda")
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        activeSheet = .settings
                    } label: {
                        Image(systemName: "gearshape")
                    }
                }
            }
            .sheet(item: $activeSheet, onDismiss: { activeSheet = nil }) { sheet in
                switch sheet {
                case .settings:
                    SettingsView()
                case .newWorkout:
                    WorkoutEditorView(workout: nil)
                case .edit(let workout):
                    WorkoutEditorView(workout: workout)
                case .freeSession:
                    FreeSessionView()
                case .importWorkout(let payload):
                    WorkoutImportView(data: payload.data, fileName: payload.fileName)
                }
            }
            .fileImporter(
                isPresented: $showImporter,
                allowedContentTypes: [.json],
                allowsMultipleSelection: false
            ) { result in
                handleImport(result)
            }
            .alert(
                "Importazione non riuscita",
                isPresented: Binding(get: { importError != nil }, set: { if !$0 { importError = nil } })
            ) {
                Button("OK", role: .cancel) { importError = nil }
            } message: {
                Text(importError ?? "")
            }
        }
    }

    private func card(_ workout: Workout) -> some View {
        NavigationLink {
            WorkoutDetailView(workout: workout)
        } label: {
            WorkoutCard(workout: workout)
        }
        .buttonStyle(.plain)
        .contextMenu {
            Button {
                activeSheet = .edit(workout)
            } label: {
                Label("Modifica", systemImage: "slider.horizontal.3")
            }
            Button {
                duplicate(workout)
            } label: {
                Label("Duplica", systemImage: "plus.square.on.square")
            }
            if !workout.isPreset {
                Button(role: .destructive) {
                    delete(workout)
                } label: {
                    Label("Elimina", systemImage: "trash")
                }
            }
        }
    }

    private var freeSessionCard: some View {
        Button {
            activeSheet = .freeSession
        } label: {
            HStack(spacing: 14) {
                IconBadge(symbol: "stopwatch", tint: Palette.accent, size: 44)

                VStack(alignment: .leading, spacing: 3) {
                    Text("Allenamento libero")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                    Text("Scegli gli esercizi e parti subito, senza scheda")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.leading)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
            .padding(16)
            .background(Palette.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private var sportFilterRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                FilterChip(text: "Tutti", isSelected: sportFilter == nil) {
                    sportFilter = nil
                }
                ForEach(Sport.allCases) { sport in
                    FilterChip(text: sport.title, isSelected: sportFilter == sport, tint: sport.tint) {
                        sportFilter = sportFilter == sport ? nil : sport
                    }
                }
            }
            .padding(.horizontal, 20)
        }
        .padding(.horizontal, -20)
        .padding(.top, -4)
    }

    private func sectionLabel(_ text: String) -> some View {
        Text(text)
            .font(.headline)
            .padding(.top, 4)
    }

    private func duplicate(_ workout: Workout) {
        let copy = Workout(
            title: workout.title + " copia",
            subtitle: workout.subtitle,
            focus: workout.focus,
            goal: workout.goal,
            isPreset: false,
            blocks: workout.blocks
        )
        modelContext.insert(copy)
        try? modelContext.save()
    }

    private func delete(_ workout: Workout) {
        modelContext.delete(workout)
        try? modelContext.save()
    }

    private func handleImport(_ result: Result<[URL], Error>) {
        switch result {
        case .success(let urls):
            guard let url = urls.first else { return }

            let scoped = url.startAccessingSecurityScopedResource()
            defer {
                if scoped { url.stopAccessingSecurityScopedResource() }
            }

            guard let data = try? Data(contentsOf: url), !data.isEmpty else {
                importError = "Non riesco a leggere il file scelto."
                return
            }

            activeSheet = .importWorkout(ImportPayload(data: data, fileName: url.lastPathComponent))
        case .failure:
            importError = "Non riesco ad aprire il file scelto."
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                Text(greeting.uppercased())
                    .font(.caption.weight(.bold))
                    .kerning(1.2)
                    .foregroundStyle(Palette.accent)
                Text("Pronto per la sessione di oggi?")
                    .font(.title2.bold())
                Text("Scegli un obiettivo e lascia che il player scandisca riscaldamento, lavoro e stretching.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            HStack(spacing: 10) {
                StatTile(value: "\(weekSessions.count)", label: "sessioni · 7 giorni")
                StatTile(value: "\(weekMinutes)", label: "minuti")
                StatTile(value: "\(weekSets)", label: "serie")
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }
}

struct WorkoutCard: View {
    let workout: Workout

    private var badgeSymbol: String {
        workout.sport?.symbol ?? workout.goal.symbol
    }

    private var badgeTitle: String {
        if let sport = workout.sport {
            return "PACCHETTO \(sport.title.uppercased())"
        }
        return workout.goal.title.uppercased()
    }

    private var badgeTint: Color {
        workout.sport?.tint ?? workout.goal.tint
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 10) {
                Image(systemName: badgeSymbol)
                    .font(.caption.weight(.bold))
                Text(badgeTitle)
                    .font(.caption2.weight(.bold))
                    .kerning(0.8)
                if !workout.isPreset {
                    Text("PERSONALE")
                        .font(.caption2.weight(.bold))
                        .kerning(0.8)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Text("circa \(workout.estimatedMinutes) min")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
            }
            .foregroundStyle(badgeTint)

            VStack(alignment: .leading, spacing: 4) {
                Text(workout.title)
                    .font(.title3.bold())
                    .foregroundStyle(.primary)
                Text(workout.subtitle)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Divider()

            HStack(spacing: 14) {
                Label("\(workout.exerciseCount) esercizi", systemImage: "list.bullet")
                Label("\(workout.setCount) serie", systemImage: "repeat")
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
            .font(.caption)
            .foregroundStyle(.secondary)
        }
        .padding(18)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }
}
