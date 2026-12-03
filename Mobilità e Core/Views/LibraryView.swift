//
//  LibraryView.swift
//  Mobilità e Core
//

import SwiftData
import SwiftUI

struct LibraryView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Exercise.name) private var exercises: [Exercise]
    @Query(sort: \Workout.title) private var workouts: [Workout]
    @State private var search = ""
    @State private var category: ExerciseCategory?
    @State private var district: MuscleDistrict?
    @State private var movement: MovementType?
    @State private var onlyFavorites = false
    @State private var onlyOwned = false
    @AppStorage("ownedEquipmentMask") private var ownedEquipment = OwnedEquipment.allMask
    @State private var activeSheet: ActiveSheet?

    private enum ActiveSheet: Identifiable {
        case newExercise
        case edit(Exercise)

        var id: String {
            switch self {
            case .newExercise: return "new"
            case .edit(let exercise): return exercise.uid
            }
        }
    }

    private struct CategoryGroup: Identifiable {
        let category: ExerciseCategory
        let items: [Exercise]
        var id: String { category.rawValue }
    }

    /// Testo cercato senza spazi ai lati.
    private var query: String {
        search.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var filtered: [Exercise] {
        exercises.filter { exercise in
            let matchesCategory = category == nil || exercise.category == category
            let matchesDistrict = district == nil || exercise.district == district
            let matchesMovement = movement.map { exercise.movements.contains($0) } ?? true
            let matchesEquipment = !onlyOwned
                || OwnedEquipment.owns(exercise.equipment, mask: ownedEquipment)
            let matchesSearch = query.isEmpty
                || exercise.name.localizedStandardContains(query)
                || exercise.instructions.localizedStandardContains(query)
            return matchesCategory && matchesDistrict && matchesMovement && matchesEquipment && matchesSearch
        }
    }

    private var groups: [CategoryGroup] {
        ExerciseCategory.allCases.compactMap { current in
            let items = filtered.filter { $0.category == current && !$0.isFavorite }
            return items.isEmpty ? nil : CategoryGroup(category: current, items: items)
        }
    }

    private var favoriteGroup: [Exercise] {
        filtered.filter { $0.isFavorite }
    }

    private var favoritesSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: "star.fill")
                    .font(.caption.weight(.bold))
                Text("Preferiti")
                    .font(.headline)
                Spacer()
                Text("\(favoriteGroup.count)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .foregroundStyle(Palette.amber)

            VStack(spacing: 0) {
                ForEach(Array(favoriteGroup.enumerated()), id: \.element.uid) { index, exercise in
                    exerciseLink(exercise)

                    if index < favoriteGroup.count - 1 {
                        Divider()
                            .padding(.leading, 56)
                    }
                }
            }
            .background(Palette.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
    }

    private func exerciseLink(_ exercise: Exercise) -> some View {
        HStack(spacing: 2) {
            NavigationLink {
                ExerciseDetailView(exercise: exercise)
            } label: {
                ExerciseRow(
                    exercise: exercise,
                    missingEquipment: OwnedEquipment.missing(exercise.equipment)
                )
            }
            .buttonStyle(.plain)

            favoriteButton(exercise)
        }
        .padding(.trailing, 10)
        .contextMenu {
            Button {
                toggleFavorite(exercise)
            } label: {
                Label(
                    exercise.isFavorite ? "Rimuovi dai preferiti" : "Aggiungi ai preferiti",
                    systemImage: exercise.isFavorite ? "star.slash" : "star"
                )
            }

            if exercise.isCustom {
                Button {
                    activeSheet = .edit(exercise)
                } label: {
                    Label("Modifica", systemImage: "slider.horizontal.3")
                }
                Button(role: .destructive) {
                    delete(exercise)
                } label: {
                    Label("Elimina", systemImage: "trash")
                }
            }
        }
    }

    private func favoriteButton(_ exercise: Exercise) -> some View {
        Button {
            toggleFavorite(exercise)
        } label: {
            Image(systemName: exercise.isFavorite ? "star.fill" : "star")
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(exercise.isFavorite ? Palette.amber : Color.secondary.opacity(0.4))
                .frame(width: 38, height: 38)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(exercise.isFavorite ? "Rimuovi dai preferiti" : "Aggiungi ai preferiti")
    }

    private func toggleFavorite(_ exercise: Exercise) {
        withAnimation(.snappy) {
            exercise.isFavorite.toggle()
        }
        try? modelContext.save()
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    summary
                    sportPackagesSection

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            FilterChip(text: "Tutte", isSelected: category == nil && !onlyFavorites && !onlyOwned && movement == nil) {
                                category = nil
                                onlyFavorites = false
                                onlyOwned = false
                                movement = nil
                            }
                            FilterChip(text: "Preferiti", isSelected: onlyFavorites, tint: Palette.amber) {
                                onlyFavorites.toggle()
                            }
                            FilterChip(text: "I miei attrezzi", isSelected: onlyOwned, tint: Palette.green) {
                                onlyOwned.toggle()
                            }
                            ForEach(ExerciseCategory.allCases) { item in
                                FilterChip(text: item.title, isSelected: category == item, tint: item.tint) {
                                    category = category == item ? nil : item
                                }
                            }
                        }
                        .padding(.horizontal, 20)
                    }
                    .padding(.horizontal, -20)

                    districtFilter

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(MovementType.allCases) { type in
                                FilterChip(
                                    text: type.title,
                                    isSelected: movement == type,
                                    tint: type.tint
                                ) {
                                    movement = movement == type ? nil : type
                                }
                            }
                        }
                        .padding(.horizontal, 20)
                    }
                    .padding(.horizontal, -20)

                    if !favoriteGroup.isEmpty {
                        favoritesSection
                    }

                    if groups.isEmpty {
                        if favoriteGroup.isEmpty {
                            if query.isEmpty {
                                EmptyStateView(
                                    title: onlyFavorites ? "Nessun preferito" : "Nessun esercizio",
                                    message: onlyFavorites
                                        ? "Tocca la stella di un esercizio per ritrovarlo qui in cima."
                                        : "Prova a cambiare filtro o cerca un altro distretto.",
                                    symbol: onlyFavorites ? "star" : "magnifyingglass"
                                )
                            } else {
                                SearchEmptyState(
                                    query: query,
                                    message: "Nessun esercizio ha questo testo nel nome o nelle istruzioni. Prova con un'altra parola, oppure togli i filtri.",
                                    onClear: { search = "" }
                                )
                            }
                        }
                    } else {
                        ForEach(groups) { group in
                            VStack(alignment: .leading, spacing: 10) {
                                HStack(spacing: 8) {
                                    Image(systemName: group.category.symbol)
                                        .font(.caption.weight(.bold))
                                    Text(group.category.title)
                                        .font(.headline)
                                    Spacer()
                                    Text("\(group.items.count)")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                .foregroundStyle(group.category.tint)

                                VStack(spacing: 0) {
                                    ForEach(Array(group.items.enumerated()), id: \.element.uid) { index, exercise in
                                        exerciseLink(exercise)

                                        if index < group.items.count - 1 {
                                            Divider()
                                                .padding(.leading, 56)
                                        }
                                    }
                                }
                                .background(Palette.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                            }
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 28)
            }
            .background(Palette.background)
            .navigationTitle("Libreria")
            .searchable(
                text: $search,
                placement: .navigationBarDrawer(displayMode: .always),
                prompt: "Cerca esercizi"
            )
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        activeSheet = .newExercise
                    } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel("Nuovo esercizio")
                }
            }
            .sheet(item: $activeSheet, onDismiss: { activeSheet = nil }) { sheet in
                switch sheet {
                case .newExercise:
                    ExerciseEditorView(exercise: nil)
                case .edit(let exercise):
                    ExerciseEditorView(exercise: exercise)
                }
            }
        }
    }

    private var sportPackages: [Workout] {
        Sport.allCases.compactMap { sport in
            workouts.first { $0.sport == sport }
        }
    }

    @ViewBuilder
    private var sportPackagesSection: some View {
        if !sportPackages.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                Text("Pacchetti per sport")
                    .font(.headline)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(sportPackages) { workout in
                            NavigationLink {
                                WorkoutDetailView(workout: workout)
                            } label: {
                                sportPackageCard(workout)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 20)
                }
                .padding(.horizontal, -20)
            }
        }
    }

    private func sportPackageCard(_ workout: Workout) -> some View {
        let tint = workout.sport?.tint ?? Palette.accent

        return VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: workout.sport?.symbol ?? "figure.run")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(tint)
                Spacer()
                Text("\(workout.exerciseCount)")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(workout.sport?.title ?? workout.title)
                    .font(.subheadline.bold())
                Text(workout.sport?.tagline ?? workout.subtitle)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Text("~\(workout.estimatedMinutes) min")
                .font(.caption2)
                .foregroundStyle(tint)
                .monospacedDigit()
        }
        .padding(14)
        .frame(width: 178, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private var summary: some View {
        HStack(spacing: 10) {
            StatTile(value: "\(exercises.count)", label: "esercizi")
            StatTile(value: "\(exercises.filter { $0.isCustom }.count)", label: "personalizzati")
            StatTile(value: "\(ExerciseCategory.allCases.count)", label: "categorie")
        }
    }

    private var districtFilter: some View {
        HStack {
            Text("Distretto")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)

            Spacer()

            Menu {
                Button("Tutti i distretti") { district = nil }
                ForEach(MuscleDistrict.allCases) { item in
                    Button(item.title) {
                        district = district == item ? nil : item
                    }
                }
            } label: {
                HStack(spacing: 6) {
                    Text(district?.title ?? "Tutti")
                        .font(.subheadline.weight(.semibold))
                    Image(systemName: "chevron.down")
                        .font(.caption2.weight(.bold))
                }
                .foregroundStyle(Palette.accent)
            }
        }
    }

    private func delete(_ exercise: Exercise) {
        modelContext.delete(exercise)
        try? modelContext.save()
    }
}

struct ExerciseRow: View {
    let exercise: Exercise
    var missingEquipment: Equipment? = nil

    var body: some View {
        HStack(spacing: 14) {
            IconBadge(symbol: exercise.symbol, tint: exercise.category.tint, size: 40)
            VStack(alignment: .leading, spacing: 3) {
                Text(exercise.name)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                    .multilineTextAlignment(.leading)
                Text(exercise.subtitleText)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                if let missingEquipment {
                    Text("Serve \(missingEquipment.title.lowercased())")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(Palette.orange)
                }
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 3) {
                Text(exercise.targetText)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
                if exercise.hasMedia {
                    Text("GIF")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(exercise.category.tint)
                }
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
        .contentShape(Rectangle())
    }
}
