//
//  WorkoutDetailView.swift
//  Mobilità e Core
//

import SwiftData
import SwiftUI

struct WorkoutDetailView: View {
    let workout: Workout

    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Exercise.name) private var exercises: [Exercise]
    @State private var showPlayer = false
    @State private var warmupWorkout: Workout?
    @State private var activeSheet: ActiveSheet?
    @State private var exportURL: URL?
    @State private var startAdapted = true
    @State private var showCheckin = false
    @State private var checkinSaved = false
    @State private var pendingStart: PendingStart?
    @AppStorage("ownedEquipmentMask") private var ownedEquipment = OwnedEquipment.allMask

    /// Cosa stava per partire quando sono arrivate le domande di oggi.
    private enum PendingStart {
        case workout
        case warmup(WarmupPlanner.Suggestion)
    }

    private enum ActiveSheet: Identifiable {
        case block(BlockPlan)
        case editor
        case export

        var id: String {
            switch self {
            case .block(let block): return block.id.uuidString
            case .editor: return "editor"
            case .export: return "export"
            }
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                headerCard
                warmupCard

                ForEach(Phase.allCases) { phase in
                    let blocks = workout.blocks.filter { $0.phase == phase }
                    if !blocks.isEmpty {
                        phaseSection(phase: phase, blocks: blocks)
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 24)
        }
        .background(Palette.background)
        .navigationTitle(workout.sport?.title ?? workout.goal.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    withAnimation(.snappy) {
                        workout.isFavorite.toggle()
                    }
                    try? modelContext.save()
                } label: {
                    Image(systemName: workout.isFavorite ? "star.fill" : "star")
                        .foregroundStyle(workout.isFavorite ? Palette.amber : Color.secondary)
                }
                .accessibilityLabel(workout.isFavorite ? "Rimuovi dai preferiti" : "Aggiungi ai preferiti")
            }
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button {
                        activeSheet = .editor
                    } label: {
                        Label("Modifica scheda", systemImage: "slider.horizontal.3")
                    }
                    Button {
                        duplicate()
                    } label: {
                        Label("Duplica scheda", systemImage: "plus.square.on.square")
                    }
                    Button {
                        export()
                    } label: {
                        Label("Esporta scheda", systemImage: "square.and.arrow.up")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
            }
        }
        .safeAreaInset(edge: .bottom) { startBar }
        .fullScreenCover(isPresented: $showPlayer) {
            if let warmupWorkout {
                PlayerView(workout: warmupWorkout)
            } else {
                PlayerView(workout: workout)
            }
        }
        .sheet(item: $activeSheet, onDismiss: { activeSheet = nil }) { sheet in
            switch sheet {
            case .block(let block):
                NavigationStack {
                    Group {
                        if let exercise = exercise(for: block) {
                            ExerciseDetailView(exercise: exercise)
                        } else {
                            VStack(spacing: 12) {
                                Text(block.name).font(.headline)
                                Text(block.detailText).font(.subheadline).foregroundStyle(.secondary)
                            }
                            .padding(24)
                        }
                    }
                    .toolbar {
                        ToolbarItem(placement: .topBarTrailing) {
                            Button("Chiudi") { activeSheet = nil }
                        }
                    }
                }
            case .editor:
                WorkoutEditorView(workout: workout)
            case .export:
                if let exportURL {
                    ShareSheet(items: [exportURL])
                }
            }
        }
        .sheet(isPresented: $showCheckin, onDismiss: checkinClosed) {
            NavigationStack {
                DailyCheckinView { _ in
                    checkinSaved = true
                    showCheckin = false
                }
            }
        }
    }

    private var headerCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                IconBadge(symbol: workout.goal.symbol, tint: workout.goal.tint, size: 52)
                VStack(alignment: .leading, spacing: 3) {
                    Text(workout.goal.title.uppercased())
                        .font(.caption2.weight(.bold))
                        .kerning(0.8)
                        .foregroundStyle(workout.goal.tint)
                    Text(workout.title)
                        .font(.title2.bold())
                }
                Spacer()
            }

            Text(workout.subtitle)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            FlowLayout(spacing: 8) {
                TagChip(text: "\(workout.exerciseCount) esercizi", tint: workout.goal.tint)
                TagChip(text: "\(workout.setCount) serie", tint: workout.goal.tint)
                TagChip(text: "~\(workout.estimatedMinutes) min", tint: workout.goal.tint)
                if let sport = workout.sport {
                    TagChip(text: "Pacchetto \(sport.title.lowercased())", tint: sport.tint)
                }
                if let circuit = workout.circuitText {
                    TagChip(text: circuit, tint: Palette.orange)
                }
            }

            Text("Focus: \(workout.focus)")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private func phaseSection(phase: Phase, blocks: [BlockPlan]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            PhaseHeader(phase: phase, count: blocks.count)

            VStack(spacing: 0) {
                ForEach(Array(blocks.enumerated()), id: \.element.id) { index, block in
                    Button {
                        activeSheet = .block(block)
                    } label: {
                        blockRow(block)
                    }
                    .buttonStyle(.plain)

                    if index < blocks.count - 1 {
                        Divider()
                            .padding(.leading, 58)
                    }
                }
            }
            .background(Palette.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
    }

    private func blockRow(_ block: BlockPlan) -> some View {
        HStack(spacing: 14) {
            IconBadge(symbol: block.symbol, tint: block.phase.color, size: 40)
            VStack(alignment: .leading, spacing: 3) {
                Text(block.name)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                    .multilineTextAlignment(.leading)
                Text(block.detailText)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                if let missing = OwnedEquipment.missing(block.equipment) {
                    Text("Serve \(missing.title.lowercased())")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(Palette.orange)
                }
            }
            Spacer()
            Image(systemName: "info.circle")
                .font(.footnote)
                .foregroundStyle(.tertiary)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .contentShape(Rectangle())
    }

    // MARK: - Riscaldamento

    private var warmupSuggestion: WarmupPlanner.Suggestion {
        WarmupPlanner.suggestion(for: workout, exercises: exercises)
    }

    @ViewBuilder
    private var warmupCard: some View {
        let suggestion = warmupSuggestion

        if suggestion.isAvailable {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 8) {
                    Text("Riscaldamento")
                        .font(.headline)
                    Spacer(minLength: 6)
                    Text("prima della scheda")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                VStack(spacing: 0) {
                    ForEach(Array(suggestion.exercises.enumerated()), id: \.offset) { index, exercise in
                        HStack(spacing: 12) {
                            IconBadge(symbol: exercise.symbol, tint: Palette.orange, size: 36)

                            VStack(alignment: .leading, spacing: 2) {
                                Text(exercise.name)
                                    .font(.subheadline.weight(.semibold))
                                    .lineLimit(1)
                                Text("1 serie · \(max(20, exercise.defaultSeconds)) s")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .monospacedDigit()
                            }

                            Spacer(minLength: 0)
                        }
                        .padding(.vertical, 8)

                        if index < suggestion.exercises.count - 1 {
                            Divider()
                                .padding(.leading, 48)
                        }
                    }
                }

                Button {
                    startWarmup(suggestion)
                } label: {
                    Label("Riscaldati prima", systemImage: "figure.flexibility")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 4)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .buttonBorderShape(.capsule)
                .tint(Palette.orange)

                Text("Il riscaldamento non entra nella scheda: puoi anche iniziare senza, dal pulsante in basso.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Palette.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
    }

    private func startWarmup(_ suggestion: WarmupPlanner.Suggestion) {
        begin(.warmup(suggestion))
    }

    /// Prima di partire chiede come stai oggi: le domande tornano una volta al
    /// giorno, prima della prima seduta.
    private func begin(_ start: PendingStart) {
        guard DailyCheckin.load() == nil else {
            launch(start)
            return
        }

        pendingStart = start
        showCheckin = true
    }

    /// La seduta di oggi: intera, con meno serie o di recupero.
    private func launch(_ start: PendingStart) {
        let session = DailyCheckin.load()?.session(for: startWorkout(), exercises: exercises)
            ?? .full(startWorkout())

        switch start {
        case .workout:
            warmupWorkout = session.workout
        case .warmup(let suggestion):
            warmupWorkout = Workout(
                title: workout.title,
                subtitle: workout.subtitle,
                focus: workout.focus,
                goal: workout.goal,
                isPreset: false,
                blocks: suggestion.blocks + session.workout.blocks,
                sport: workout.sport,
                isCircuit: workout.isCircuit,
                rounds: workout.rounds,
                roundRestSeconds: workout.roundRestSeconds
            )
        }

        showPlayer = true
    }

    /// Il questionario si è chiuso: si parte con la seduta adatta a oggi.
    private func checkinClosed() {
        guard checkinSaved else {
            pendingStart = nil
            return
        }

        checkinSaved = false

        guard let start = pendingStart else { return }
        pendingStart = nil
        launch(start)
    }

    private var startBar: some View {
        VStack(spacing: 8) {
            if let advice = clinicalAdvice {
                VStack(alignment: .leading, spacing: 6) {
                    Toggle("Adatta all'infortunio", isOn: $startAdapted)

                    Text("\(advice.summary)")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)

                    if startAdapted {
                        Text(adaptedSummary(advice))
                            .font(.caption2)
                            .foregroundStyle(Palette.orange)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .padding(10)
                .background(Palette.inset, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            }

            Button {
                begin(.workout)
            } label: {
                Label("Inizia allenamento", systemImage: "play.fill")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 4)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .buttonBorderShape(.capsule)
            .tint(workout.goal.tint)

            Text("\(startWorkout().exerciseCount) esercizi · circa \(startWorkout().estimatedMinutes) minuti · countdown incluso")
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 20)
        .padding(.top, 10)
        .padding(.bottom, 6)
        .background(.bar)
    }

    /// Le indicazioni del fisioterapista, quando la scheda le tocca.
    private var clinicalAdvice: ClinicalPlan? {
        guard let plan = ClinicalPlan.load(), plan.conflicts(with: workout.blocks) else { return nil }
        return plan
    }

    private func adaptedSummary(_ advice: ClinicalPlan) -> String {
        let count = workout.blocks.count - advice.adapting(workout.blocks).count
        guard count > 0 else { return "Nessun esercizio da togliere: la scheda resta intera." }
        return count == 1
            ? "Tolgo 1 esercizio che lavora la zona o i movimenti da evitare."
            : "Tolgo \(count) esercizi che lavorano la zona o i movimenti da evitare."
    }

    /// La scheda da avviare: intera, oppure senza gli esercizi che peggiorano
    /// l'infortunio indicato dal fisioterapista.
    private func startWorkout() -> Workout {
        guard let advice = clinicalAdvice, startAdapted else { return workout }

        let blocks = advice.adapting(workout.blocks)
        guard blocks.count != workout.blocks.count else { return workout }

        return Workout(
            title: workout.title,
            subtitle: workout.subtitle,
            focus: workout.focus,
            goal: workout.goal,
            isPreset: false,
            blocks: blocks,
            sport: workout.sport,
            isCircuit: workout.isCircuit,
            rounds: workout.rounds,
            roundRestSeconds: workout.roundRestSeconds
        )
    }

    private func exercise(for block: BlockPlan) -> Exercise? {
        exercises.first { $0.uid == block.exerciseID }
    }

    private func duplicate() {
        let copy = Workout(
            title: workout.title + " copia",
            subtitle: workout.subtitle,
            focus: workout.focus,
            goal: workout.goal,
            isPreset: false,
            blocks: workout.blocks,
            isCircuit: workout.isCircuit,
            rounds: workout.rounds,
            roundRestSeconds: workout.roundRestSeconds
        )
        modelContext.insert(copy)
        try? modelContext.save()
    }

    private func export() {
        guard let url = WorkoutTransfer.writeFile(for: workout) else { return }
        exportURL = url
        activeSheet = .export
    }
}
