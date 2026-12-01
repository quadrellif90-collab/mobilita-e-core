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
    @State private var activeSheet: ActiveSheet?
    @State private var exportURL: URL?
    @AppStorage("ownedEquipmentMask") private var ownedEquipment = OwnedEquipment.allMask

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
            PlayerView(workout: workout)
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

    private var startBar: some View {
        VStack(spacing: 8) {
            Button {
                showPlayer = true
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

            Text("\(workout.exerciseCount) esercizi · circa \(workout.estimatedMinutes) minuti · countdown incluso")
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 20)
        .padding(.top, 10)
        .padding(.bottom, 6)
        .background(.bar)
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
