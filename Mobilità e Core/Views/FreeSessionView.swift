//
//  FreeSessionView.swift
//  Mobilità e Core
//

import SwiftData
import SwiftUI

struct FreeSessionView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Exercise.name) private var exercises: [Exercise]

    @State private var search = ""
    @State private var category: ExerciseCategory?
    @State private var district: MuscleDistrict?
    @State private var goal: TrainingGoal?
    @State private var blocks: [BlockPlan] = []
    @State private var showSettings = false
    @State private var showSaveDialog = false
    @State private var scheduleName = ""
    @State private var activeWorkout: Workout?
    @State private var showPlayer = false

    // MARK: - Dati derivati

    private var filtered: [Exercise] {
        exercises.filter { exercise in
            if let category, exercise.category != category { return false }
            if let district, exercise.district != district { return false }
            if let goal, !exercise.goals.contains(goal) { return false }
            if !search.isEmpty {
                let haystack = exercise.name + " " + exercise.district.title + " "
                    + exercise.category.title + " " + exercise.instructions
                if !haystack.localizedCaseInsensitiveContains(search) { return false }
            }
            return true
        }
    }

    private var selectedExercises: [Exercise] {
        blocks.compactMap { block in
            exercises.first { $0.uid == block.exerciseID }
        }
    }

    private var estimatedMinutes: Int {
        let seconds = blocks.reduce(0) { $0 + 5 + $1.estimatedSeconds }
        return max(1, Int((Double(seconds) / 60.0).rounded()))
    }

    private var sessionGoal: TrainingGoal {
        var counts: [TrainingGoal: Int] = [:]
        for exercise in selectedExercises {
            for goal in exercise.goals {
                counts[goal, default: 0] += 1
            }
        }
        return counts.max { $0.value < $1.value }?.key ?? .mobilita
    }

    private var summaryTitle: String {
        switch blocks.count {
        case 0: return "Nessun esercizio selezionato"
        case 1: return "1 esercizio selezionato"
        default: return "\(blocks.count) esercizi selezionati"
        }
    }

    // MARK: - Vista

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    summaryCard
                    filterRow

                    if filtered.isEmpty {
                        EmptyStateView(
                            title: "Nessun esercizio",
                            message: "Cambia filtro o cerca un altro esercizio.",
                            symbol: "magnifyingglass"
                        )
                    } else {
                        exerciseList
                    }

                    Button {
                        scheduleName = "Scheda \(Date().formatted(.dateTime.day().month(.wide)))"
                        showSaveDialog = true
                    } label: {
                        Label("Salva come scheda personale", systemImage: "square.and.arrow.down")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .buttonBorderShape(.capsule)
                    .disabled(blocks.isEmpty)
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 24)
            }
            .background(Palette.background)
            .searchable(text: $search, prompt: "Cerca esercizi")
            .navigationTitle("Allenamento libero")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        dismiss()
                    } label: {
                        Text("Annulla")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Palette.accent)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 6)
                            .background(Palette.accent.opacity(0.12), in: Capsule())
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        start()
                    } label: {
                        Text("Avvia")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 6)
                            .background(Palette.accent.opacity(blocks.isEmpty ? 0.35 : 1), in: Capsule())
                    }
                    .disabled(blocks.isEmpty)
                }
            }
            .safeAreaInset(edge: .bottom) { bottomBar }
            .sheet(isPresented: $showSettings) {
                FreeSessionSettingsView(blocks: $blocks)
            }
            .alert("Salva come scheda", isPresented: $showSaveDialog) {
                TextField("Nome della scheda", text: $scheduleName)
                Button("Salva") { saveSchedule() }
                Button("Annulla", role: .cancel) { }
            } message: {
                Text("La selezione diventa una scheda personale con \(blocks.count) esercizi.")
            }
            .fullScreenCover(isPresented: $showPlayer, onDismiss: { dismiss() }) {
                if let activeWorkout {
                    PlayerView(workout: activeWorkout)
                }
            }
        }
    }

    private var summaryCard: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text(summaryTitle)
                    .font(.title3.bold())
                    .foregroundStyle(.primary)
                Text(blocks.isEmpty ? "Scegli almeno un esercizio" : "Circa \(estimatedMinutes) min")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Button {
                showSettings = true
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "slider.horizontal.3")
                    Text("Modifica serie")
                }
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Palette.accent)
                .padding(.horizontal, 14)
                .padding(.vertical, 9)
                .background(Palette.accent.opacity(0.12), in: Capsule())
            }
            .buttonStyle(.plain)
            .disabled(blocks.isEmpty)
            .opacity(blocks.isEmpty ? 0.4 : 1)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private var filterRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                FilterChip(text: "Tutti", isSelected: category == nil) {
                    category = nil
                }

                ForEach(ExerciseCategory.allCases) { item in
                    FilterChip(text: item.title, isSelected: category == item, tint: item.tint) {
                        category = category == item ? nil : item
                    }
                }

                Menu {
                    Button("Tutti i distretti") { district = nil }
                    ForEach(MuscleDistrict.allCases) { item in
                        Button(item.title) { district = district == item ? nil : item }
                    }
                } label: {
                    filterPill(district?.title ?? "Distretto")
                }

                Menu {
                    Button("Tutti gli obiettivi") { goal = nil }
                    ForEach(TrainingGoal.allCases) { item in
                        Button(item.title) { goal = goal == item ? nil : item }
                    }
                } label: {
                    filterPill(goal?.title ?? "Obiettivo")
                }
            }
            .padding(.horizontal, 20)
        }
        .padding(.horizontal, -20)
    }

    private func filterPill(_ text: String) -> some View {
        HStack(spacing: 5) {
            Text(text)
                .font(.subheadline.weight(.semibold))
            Image(systemName: "chevron.down")
                .font(.caption2.weight(.bold))
        }
        .foregroundStyle(Palette.accent)
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(Palette.inset, in: Capsule())
    }

    private var exerciseList: some View {
        VStack(spacing: 0) {
            ForEach(Array(filtered.enumerated()), id: \.element.uid) { index, exercise in
                row(exercise)

                if index < filtered.count - 1 {
                    Divider()
                        .padding(.leading, 74)
                }
            }
        }
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private func row(_ exercise: Exercise) -> some View {
        let plan = block(for: exercise)
        let isSelected = blocks.contains { $0.exerciseID == exercise.uid }

        return Button {
            toggle(exercise)
        } label: {
            HStack(spacing: 14) {
                IconBadge(symbol: exercise.symbol, tint: exercise.category.tint, size: 44)

                VStack(alignment: .leading, spacing: 3) {
                    Text(exercise.name)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                        .multilineTextAlignment(.leading)
                    Text(subtitle(for: exercise, plan: plan))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.leading)
                }

                Spacer()

                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.title2)
                    .foregroundStyle(isSelected ? Palette.accent : Color.secondary.opacity(0.35))
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var bottomBar: some View {
        HStack(spacing: 12) {
            Text("Partenza tra pochi secondi")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            Spacer()

            Button {
                start()
            } label: {
                Text("Avvia allenamento")
                    .font(.headline)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 4)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .buttonBorderShape(.capsule)
            .tint(Palette.accent)
            .disabled(blocks.isEmpty)
        }
        .padding(12)
        .padding(.leading, 6)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .padding(.horizontal, 20)
        .padding(.bottom, 8)
        .background(Palette.background)
    }

    // MARK: - Aiutanti

    private func block(for exercise: Exercise) -> BlockPlan {
        blocks.first { $0.exerciseID == exercise.uid }
            ?? BlockPlan(phase: .lavoro, exercise: exercise, sets: 3, rest: exercise.defaultRest)
    }

    private func subtitle(for exercise: Exercise, plan: BlockPlan) -> String {
        let goalTitle = exercise.goals.first?.title ?? exercise.category.title
        let target = plan.mode == .reps ? "\(plan.reps) rip" : "\(plan.workSeconds) s"
        return "\(exercise.category.title) · \(goalTitle) · \(plan.sets) serie · \(target)"
    }

    private func toggle(_ exercise: Exercise) {
        if let index = blocks.firstIndex(where: { $0.exerciseID == exercise.uid }) {
            blocks.remove(at: index)
        } else {
            blocks.append(BlockPlan(phase: .lavoro, exercise: exercise, sets: 3, rest: exercise.defaultRest))
        }
    }

    private func start() {
        guard !blocks.isEmpty else { return }

        activeWorkout = Workout(
            title: "Allenamento libero",
            subtitle: "Esercizi scelti al volo",
            focus: "\(blocks.count) esercizi scelti al volo",
            goal: sessionGoal,
            isPreset: false,
            blocks: blocks
        )
        showPlayer = true
    }

    private func saveSchedule() {
        guard !blocks.isEmpty else { return }

        let trimmed = scheduleName.trimmingCharacters(in: .whitespacesAndNewlines)
        let workout = Workout(
            title: trimmed.isEmpty ? "Scheda personale" : trimmed,
            subtitle: "Creata dalla selezione rapida",
            focus: "\(blocks.count) esercizi scelti al volo",
            goal: sessionGoal,
            isPreset: false,
            blocks: blocks
        )

        modelContext.insert(workout)
        try? modelContext.save()
        dismiss()
    }
}
