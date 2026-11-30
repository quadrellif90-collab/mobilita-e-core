//
//  ExercisePickerView.swift
//  Mobilità e Core
//

import SwiftData
import SwiftUI

struct ExercisePickerView: View {
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \Exercise.name) private var exercises: [Exercise]

    let phase: Phase
    let existingIDs: Set<String>
    let onAdd: ([Exercise]) -> Void

    @State private var search = ""
    @State private var goal: TrainingGoal?
    @State private var category: ExerciseCategory?
    @State private var district: MuscleDistrict?
    @State private var selection: Set<String> = []

    private var filtered: [Exercise] {
        exercises.filter { exercise in
            if let goal, !exercise.goals.contains(goal) { return false }
            if let category, exercise.category != category { return false }
            if let district, exercise.district != district { return false }
            if !search.isEmpty {
                let haystack = exercise.name + " " + exercise.district.title + " " + exercise.category.title + " " + exercise.instructions
                if !haystack.localizedCaseInsensitiveContains(search) { return false }
            }
            return true
        }
    }

    var body: some View {
        NavigationStack {
            List {
                ForEach(filtered) { exercise in
                    row(exercise)
                }
            }
            .listStyle(.plain)
            .searchable(text: $search, prompt: "Cerca esercizi")
            .overlay {
                if filtered.isEmpty {
                    ContentUnavailableView(
                        "Nessun esercizio",
                        systemImage: "magnifyingglass",
                        description: Text("Cambia filtro o cerca un altro esercizio.")
                    )
                }
            }
            .safeAreaInset(edge: .top) { filterBar }
            .navigationTitle("Aggiungi a \(phase.title)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Annulla") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button(selection.isEmpty ? "Aggiungi" : "Aggiungi (\(selection.count))") {
                        let chosen = exercises.filter { selection.contains($0.uid) }
                        onAdd(chosen)
                        dismiss()
                    }
                    .disabled(selection.isEmpty)
                    .fontWeight(.semibold)
                }
            }
        }
    }

    private func row(_ exercise: Exercise) -> some View {
        Button {
            toggle(exercise)
        } label: {
            HStack(spacing: 12) {
                IconBadge(symbol: exercise.symbol, tint: exercise.category.tint, size: 36)

                VStack(alignment: .leading, spacing: 2) {
                    Text(exercise.name)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                        .multilineTextAlignment(.leading)
                    Text("\(exercise.district.title) · \(exercise.category.title) · \(exercise.targetText)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                if existingIDs.contains(exercise.uid) {
                    Text("in scheda")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }

                Image(systemName: selection.contains(exercise.uid) ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(selection.contains(exercise.uid) ? Palette.accent : Color.secondary.opacity(0.4))
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var filterBar: some View {
        VStack(spacing: 8) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    FilterChip(text: "Tutti", isSelected: goal == nil) {
                        goal = nil
                    }
                    ForEach(TrainingGoal.allCases) { item in
                        FilterChip(text: item.title, isSelected: goal == item, tint: item.tint) {
                            goal = goal == item ? nil : item
                        }
                    }
                }
                .padding(.horizontal, 20)
            }

            HStack(spacing: 8) {
                Menu {
                    Button("Tutte le categorie") { category = nil }
                    ForEach(ExerciseCategory.allCases) { item in
                        Button(item.title) { category = item }
                    }
                } label: {
                    filterLabel(category?.title ?? "Categoria")
                }

                Menu {
                    Button("Tutti i distretti") { district = nil }
                    ForEach(MuscleDistrict.allCases) { item in
                        Button(item.title) { district = item }
                    }
                } label: {
                    filterLabel(district?.title ?? "Distretto")
                }

                Spacer()

                Text("\(filtered.count)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
            .padding(.horizontal, 20)
        }
        .padding(.bottom, 8)
        .background(.bar)
    }

    private func filterLabel(_ text: String) -> some View {
        HStack(spacing: 5) {
            Text(text)
                .font(.subheadline.weight(.semibold))
            Image(systemName: "chevron.down")
                .font(.caption2.weight(.bold))
        }
        .foregroundStyle(Palette.accent)
        .padding(.horizontal, 12)
        .padding(.vertical, 7)
        .background(Palette.inset, in: Capsule())
    }

    private func toggle(_ exercise: Exercise) {
        if selection.contains(exercise.uid) {
            selection.remove(exercise.uid)
        } else {
            selection.insert(exercise.uid)
        }
    }
}
