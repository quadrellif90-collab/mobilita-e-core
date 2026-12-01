//
//  WorkoutEditorView.swift
//  Mobilità e Core
//

import SwiftData
import SwiftUI

struct WorkoutDraft {
    var title: String
    var subtitle: String
    var goal: TrainingGoal
    var blocks: [BlockPlan]
    var isCircuit: Bool = false
    var rounds: Int = 3
    var roundRest: Int = 60

    var estimatedMinutes: Int {
        if isCircuit {
            let work = blocks.reduce(0) { total, block in
                let seconds = block.mode == .reps ? max(15, block.reps * 3) : max(10, block.workSeconds)
                return total + 5 + seconds
            }
            let seconds = rounds * work + max(0, rounds - 1) * roundRest
            return max(5, Int((Double(seconds) / 60.0).rounded()))
        }

        let seconds = blocks.reduce(0) { $0 + 5 + $1.estimatedSeconds }
        return max(5, Int((Double(seconds) / 60.0).rounded()))
    }

    var isSaveable: Bool {
        !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !blocks.isEmpty
    }
}

struct WorkoutEditorView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    @State private var draft: WorkoutDraft
    @State private var collapsedPhases: Set<Phase> = []
    @State private var pickerPhase: Phase?
    @State private var editingBlock: BlockPlan?
    @FocusState private var titleFocused: Bool

    private let existing: Workout?

    init(workout: Workout?) {
        if let workout {
            _draft = State(
                initialValue: WorkoutDraft(
                    title: workout.title,
                    subtitle: workout.subtitle,
                    goal: workout.goal,
                    blocks: workout.blocks,
                    isCircuit: workout.isCircuit,
                    rounds: workout.rounds,
                    roundRest: workout.roundRestSeconds
                )
            )
        } else {
            _draft = State(initialValue: WorkoutDraft(title: "", subtitle: "", goal: .mobilita, blocks: []))
        }
        existing = workout
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    titleCard
                    goalChips
                    circuitCard

                    ForEach(Phase.allCases) { phase in
                        phaseCard(phase, blocks: blocks(for: phase))
                    }

                    if !draft.isSaveable {
                        Text(draft.blocks.isEmpty
                             ? "Aggiungi almeno un esercizio per salvare la scheda."
                             : "Dai un nome alla scheda per salvarla.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, 4)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 24)
            }
            .background(Palette.background)
            .scrollDismissesKeyboard(.interactively)
            .task {
                guard existing == nil else { return }
                try? await Task.sleep(for: .milliseconds(400))
                titleFocused = true
            }
            .navigationTitle(existing == nil ? "Nuova scheda" : "Modifica scheda")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        dismiss()
                    } label: {
                        Text("Annulla")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.primary)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(Color(uiColor: .secondarySystemFill), in: Capsule())
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        save()
                    } label: {
                        Text("Salva")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 6)
                            .background(Palette.accent.opacity(draft.isSaveable ? 1 : 0.35), in: Capsule())
                    }
                    .disabled(!draft.isSaveable)
                }
            }
            .safeAreaInset(edge: .bottom) { footer }
            .sheet(item: $pickerPhase, onDismiss: { pickerPhase = nil }) { phase in
                ExercisePickerView(
                    phase: phase,
                    existingIDs: Set(draft.blocks.map(\.exerciseID)),
                    onAdd: { exercises in
                        add(exercises, to: phase)
                    }
                )
            }
            .sheet(item: $editingBlock, onDismiss: { editingBlock = nil }) { block in
                BlockSettingsView(
                    block: block,
                    onSave: { updated in
                        update(updated)
                    },
                    onDelete: {
                        delete(block)
                    }
                )
            }
        }
    }

    // MARK: - Testata

    private var titleCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            TextField("Nome della scheda", text: $draft.title, axis: .vertical)
                .font(.system(size: 28, weight: .bold))
                .lineLimit(1...2)
                .textInputAutocapitalization(.sentences)
                .focused($titleFocused)

            TextField("Descrizione (facoltativa)", text: $draft.subtitle, axis: .vertical)
                .font(.subheadline)
                .lineLimit(1...3)
                .foregroundStyle(.secondary)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private var circuitCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Toggle(isOn: $draft.isCircuit.animation(.snappy)) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Circuito")
                        .font(.headline)
                        .foregroundStyle(.primary)
                    Text("Tutti gli esercizi di un giro, poi il recupero tra i giri")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .tint(Palette.accent)

            if draft.isCircuit {
                Stepper("Giri: \(draft.rounds)", value: $draft.rounds, in: 2...6)
                Stepper("Recupero tra i giri: \(draft.roundRest) s", value: $draft.roundRest, in: 0...180, step: 15)
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private var goalChips: some View {
        FlowLayout(spacing: 8) {
            ForEach(TrainingGoal.allCases) { goal in
                FilterChip(text: goal.title, isSelected: draft.goal == goal, tint: goal.tint) {
                    draft.goal = goal
                }
            }
        }
    }

    // MARK: - Fasi

    private func phaseCard(_ phase: Phase, blocks: [BlockPlan]) -> some View {
        VStack(spacing: 0) {
            Button {
                withAnimation(.snappy(duration: 0.2)) {
                    toggleCollapse(phase)
                }
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: phase.symbol)
                        .font(.subheadline.weight(.semibold))
                    Text(phase.title)
                        .font(.headline)
                    Spacer()
                    Text("\(blocks.count) \(blocks.count == 1 ? "esercizio" : "esercizi")")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Image(systemName: "chevron.up")
                        .font(.caption.weight(.bold))
                        .rotationEffect(.degrees(collapsedPhases.contains(phase) ? 180 : 0))
                }
                .foregroundStyle(phase.color)
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .background(phase.color.opacity(0.14))

            if !collapsedPhases.contains(phase) {
                VStack(spacing: 0) {
                    if blocks.isEmpty {
                        Text("Nessun esercizio")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 12)
                    } else {
                        ForEach(Array(blocks.enumerated()), id: \.element.id) { index, block in
                            blockRow(block)
                            if index < blocks.count - 1 {
                                Divider()
                                    .padding(.leading, 64)
                            }
                        }
                    }

                    addButton(phase)
                }
            }
        }
        .background(Palette.card)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private func blockRow(_ block: BlockPlan) -> some View {
        HStack(spacing: 12) {
            IconBadge(symbol: block.symbol, tint: block.phase.color, size: 40)

            VStack(alignment: .leading, spacing: 2) {
                Text(block.name)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                    .multilineTextAlignment(.leading)
                Text(block.detailText)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Image(systemName: "line.3.horizontal")
                .font(.footnote)
                .foregroundStyle(.tertiary)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .contentShape(Rectangle())
        .onTapGesture {
            editingBlock = block
        }
        .contextMenu {
            Button {
                editingBlock = block
            } label: {
                Label("Modifica parametri", systemImage: "slider.horizontal.3")
            }
            Button {
                move(block.id, direction: -1)
            } label: {
                Label("Sposta su", systemImage: "arrow.up")
            }
            Button {
                move(block.id, direction: 1)
            } label: {
                Label("Sposta giù", systemImage: "arrow.down")
            }
            Button(role: .destructive) {
                delete(block)
            } label: {
                Label("Elimina", systemImage: "trash")
            }
        }
        .draggable(block.id.uuidString)
        .dropDestination(for: String.self) { items, _ in
            guard let identifier = items.first, let draggedID = UUID(uuidString: identifier) else { return false }
            moveBlock(draggedID, onto: block.id)
            return true
        }
    }

    private func addButton(_ phase: Phase) -> some View {
        Button {
            pickerPhase = phase
        } label: {
            HStack(spacing: 6) {
                Image(systemName: "plus")
                    .font(.footnote.weight(.bold))
                Text("Aggiungi esercizio")
                    .font(.subheadline.weight(.semibold))
                Spacer()
            }
            .foregroundStyle(phase.color)
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    // MARK: - Riepilogo

    private var footer: some View {
        HStack(spacing: 0) {
            HStack(spacing: 10) {
                Image(systemName: "clock")
                    .font(.subheadline)
                    .foregroundStyle(Palette.accent)
                VStack(alignment: .leading, spacing: 1) {
                    Text("Tempo stimato")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    Text("\(draft.estimatedMinutes) min")
                        .font(.subheadline.weight(.bold))
                        .monospacedDigit()
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Divider()
                .frame(height: 30)

            HStack(spacing: 10) {
                Image(systemName: "list.bullet")
                    .font(.subheadline)
                    .foregroundStyle(Palette.accent)
                VStack(alignment: .leading, spacing: 1) {
                    Text("Esercizi")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    Text("\(draft.blocks.count)")
                        .font(.subheadline.weight(.bold))
                        .monospacedDigit()
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.leading, 16)
        }
        .padding(14)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .padding(.horizontal, 20)
        .padding(.top, 8)
        .padding(.bottom, 6)
        .background(Palette.background)
    }

    // MARK: - Azioni

    private func blocks(for phase: Phase) -> [BlockPlan] {
        draft.blocks.filter { $0.phase == phase }
    }

    private func toggleCollapse(_ phase: Phase) {
        if collapsedPhases.contains(phase) {
            collapsedPhases.remove(phase)
        } else {
            collapsedPhases.insert(phase)
        }
    }

    private func add(_ exercises: [Exercise], to phase: Phase) {
        let newBlocks = exercises.map { exercise in
            BlockPlan(phase: phase, exercise: exercise, sets: 3, rest: exercise.defaultRest)
        }
        draft.blocks.append(contentsOf: newBlocks)
        collapsedPhases.remove(phase)
    }

    private func update(_ block: BlockPlan) {
        guard let index = draft.blocks.firstIndex(where: { $0.id == block.id }) else { return }
        draft.blocks[index] = block
    }

    private func delete(_ block: BlockPlan) {
        draft.blocks.removeAll { $0.id == block.id }
    }

    private func move(_ id: UUID, direction: Int) {
        guard let block = draft.blocks.first(where: { $0.id == id }) else { return }
        let phaseBlocks = draft.blocks.filter { $0.phase == block.phase }
        guard let localIndex = phaseBlocks.firstIndex(where: { $0.id == id }) else { return }
        let targetLocalIndex = localIndex + direction
        guard phaseBlocks.indices.contains(targetLocalIndex) else { return }
        let target = phaseBlocks[targetLocalIndex]
        guard let from = draft.blocks.firstIndex(where: { $0.id == id }),
              let to = draft.blocks.firstIndex(where: { $0.id == target.id }) else { return }
        draft.blocks.swapAt(from, to)
    }

    private func moveBlock(_ draggedID: UUID, onto targetID: UUID) {
        guard draggedID != targetID,
              let from = draft.blocks.firstIndex(where: { $0.id == draggedID }),
              let target = draft.blocks.first(where: { $0.id == targetID }) else { return }

        var dragged = draft.blocks.remove(at: from)
        dragged.phase = target.phase
        let insertIndex = draft.blocks.firstIndex(where: { $0.id == targetID }).map { $0 + 1 } ?? draft.blocks.count
        draft.blocks.insert(dragged, at: min(insertIndex, draft.blocks.count))
        collapsedPhases.remove(dragged.phase)
    }

    private func save() {
        let title = draft.title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty, !draft.blocks.isEmpty else { return }

        let subtitle = draft.subtitle.trimmingCharacters(in: .whitespacesAndNewlines)
        let finalSubtitle = subtitle.isEmpty ? draft.goal.tagline : subtitle

        if let existing {
            existing.title = title
            existing.subtitle = finalSubtitle
            existing.focus = draft.goal.tagline
            existing.goalRaw = draft.goal.rawValue
            existing.isCircuit = draft.isCircuit
            existing.rounds = draft.rounds
            existing.roundRestSeconds = draft.roundRest
            existing.blocks = draft.blocks
            existing.updatedAt = Date()
        } else {
            let workout = Workout(
                title: title,
                subtitle: finalSubtitle,
                focus: draft.goal.tagline,
                goal: draft.goal,
                isPreset: false,
                blocks: draft.blocks,
                isCircuit: draft.isCircuit,
                rounds: draft.rounds,
                roundRestSeconds: draft.roundRest
            )
            modelContext.insert(workout)
        }

        try? modelContext.save()
        dismiss()
    }
}
