//
//  ExerciseEditorView.swift
//  Mobilità e Core
//

import SwiftData
import SwiftUI

struct ExerciseEditorView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    private let existing: Exercise?

    @State private var name: String
    @State private var district: MuscleDistrict
    @State private var category: ExerciseCategory
    @State private var equipment: Equipment
    @State private var goals: Set<TrainingGoal>
    @State private var mode: ExerciseMode
    @State private var seconds: Int
    @State private var reps: Int
    @State private var rest: Int
    @State private var instructions: String
    @State private var symbol: String
    @State private var gifData: Data?
    @State private var technique: String
    @State private var mistakes: String
    @State private var breathing: String
    @State private var easierText: String
    @State private var harderText: String
    @State private var confirmDelete = false
    @FocusState private var nameFocused: Bool

    init(exercise: Exercise?) {
        existing = exercise
        _name = State(initialValue: exercise?.name ?? "")
        _district = State(initialValue: exercise?.district ?? .fullBody)
        _category = State(initialValue: exercise?.category ?? .mobilita)
        _equipment = State(initialValue: exercise?.equipment ?? .corpoLibero)
        _goals = State(initialValue: Set(exercise?.goals ?? [.mobilita]))
        _mode = State(initialValue: exercise?.mode ?? .durata)
        _seconds = State(initialValue: exercise?.defaultSeconds ?? 40)
        _reps = State(initialValue: exercise?.defaultReps ?? 10)
        _rest = State(initialValue: exercise?.defaultRest ?? 20)
        _instructions = State(initialValue: exercise?.instructions ?? "")
        _symbol = State(initialValue: exercise?.symbol ?? "figure.flexibility")
        _gifData = State(initialValue: exercise?.gifData)
        _technique = State(initialValue: exercise?.technique ?? "")
        _mistakes = State(initialValue: exercise?.mistakes ?? "")
        _breathing = State(initialValue: exercise?.breathing ?? "")
        _easierText = State(initialValue: exercise?.easierText ?? "")
        _harderText = State(initialValue: exercise?.harderText ?? "")
    }

    private var isSaveable: Bool {
        !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Nome") {
                    TextField("Nome dell'esercizio", text: $name)
                        .focused($nameFocused)
                }

                Section("Classificazione") {
                    Picker("Distretto", selection: $district) {
                        ForEach(MuscleDistrict.allCases) { item in
                            Text(item.title).tag(item)
                        }
                    }
                    Picker("Categoria", selection: $category) {
                        ForEach(ExerciseCategory.allCases) { item in
                            Text(item.title).tag(item)
                        }
                    }
                }

                Section("Attrezzo") {
                    Picker("Attrezzo", selection: $equipment) {
                        ForEach(Equipment.allCases) { item in
                            Text(item.title).tag(item)
                        }
                    }
                }

                Section("Obiettivi") {
                    ForEach(TrainingGoal.allCases) { goal in
                        Toggle(goal.title, isOn: binding(for: goal))
                            .tint(goal.tint)
                    }
                }

                Section("Parametri predefiniti") {
                    Picker("Modalità", selection: $mode) {
                        ForEach(ExerciseMode.allCases) { item in
                            Text(item.title).tag(item)
                        }
                    }
                    .pickerStyle(.segmented)

                    if mode == .durata {
                        Stepper("Durata: \(seconds) s", value: $seconds, in: 5...300, step: 5)
                    } else {
                        Stepper("Ripetizioni: \(reps)", value: $reps, in: 1...100)
                    }

                    Stepper("Recupero: \(rest) s", value: $rest, in: 0...180, step: 5)
                }

                Section("Istruzioni") {
                    TextField("Come si esegue, in una o due frasi", text: $instructions, axis: .vertical)
                        .lineLimit(3...8)
                }

                Section("Tecnica") {
                    TextField("I passi della tecnica, uno per riga", text: $technique, axis: .vertical)
                        .lineLimit(3...8)

                    TextField("Gli errori comuni, uno per riga", text: $mistakes, axis: .vertical)
                        .lineLimit(2...6)

                    TextField("Come respirare durante l'esecuzione", text: $breathing, axis: .vertical)
                        .lineLimit(1...4)
                }

                Section("Più facile e più difficile") {
                    TextField("La versione più facile, quando serve", text: $easierText, axis: .vertical)
                        .lineLimit(1...4)

                    TextField("La versione più difficile, quando è il momento", text: $harderText, axis: .vertical)
                        .lineLimit(1...4)
                }

                Section("Icona") {
                    iconGrid
                }

                Section("GIF di esecuzione") {
                    GifPickerField(gifData: $gifData)
                }

                if existing != nil {
                    Section {
                        Button(role: .destructive) {
                            confirmDelete = true
                        } label: {
                            Label("Elimina esercizio", systemImage: "trash")
                        }
                    }
                }
            }
            .navigationTitle(existing == nil ? "Nuovo esercizio" : "Modifica esercizio")
            .navigationBarTitleDisplayMode(.inline)
            .scrollDismissesKeyboard(.interactively)
            .task {
                guard existing == nil else { return }
                try? await Task.sleep(for: .milliseconds(400))
                nameFocused = true
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Annulla") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Salva") { save() }
                        .fontWeight(.semibold)
                        .disabled(!isSaveable)
                }
            }
            .confirmationDialog("Eliminare questo esercizio?", isPresented: $confirmDelete, titleVisibility: .visible) {
                Button("Elimina", role: .destructive) { deleteExercise() }
                Button("Annulla", role: .cancel) { }
            } message: {
                Text("L'esercizio sparisce dalla libreria.")
            }
        }
    }

    private var iconGrid: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 6), spacing: 8) {
            ForEach(Self.symbols, id: \.self) { item in
                Button {
                    symbol = item
                } label: {
                    Image(systemName: item)
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(symbol == item ? Color.white : Color.primary)
                        .frame(width: 42, height: 42)
                        .background(
                            symbol == item ? Palette.accent : Palette.inset,
                            in: RoundedRectangle(cornerRadius: 11, style: .continuous)
                        )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.vertical, 4)
    }

    private func binding(for goal: TrainingGoal) -> Binding<Bool> {
        Binding(
            get: { goals.contains(goal) },
            set: { isOn in
                if isOn {
                    goals.insert(goal)
                } else {
                    goals.remove(goal)
                }
            }
        )
    }

    private func save() {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        let orderedGoals = TrainingGoal.allCases.filter { goals.contains($0) }
        let trimmedInstructions = instructions.trimmingCharacters(in: .whitespacesAndNewlines)

        if let existing {
            existing.name = trimmed
            existing.district = district
            existing.category = category
            existing.equipment = equipment
            existing.goalRaws = orderedGoals.map(\.rawValue)
            existing.mode = mode
            existing.defaultSeconds = max(5, seconds)
            existing.defaultReps = max(1, reps)
            existing.defaultRest = max(0, rest)
            existing.instructions = trimmedInstructions
            existing.symbol = symbol
            existing.gifData = gifData
            existing.technique = technique.trimmingCharacters(in: .whitespacesAndNewlines)
            existing.mistakes = mistakes.trimmingCharacters(in: .whitespacesAndNewlines)
            existing.breathing = breathing.trimmingCharacters(in: .whitespacesAndNewlines)
            existing.easierText = easierText.trimmingCharacters(in: .whitespacesAndNewlines)
            existing.harderText = harderText.trimmingCharacters(in: .whitespacesAndNewlines)
        } else {
            let exercise = Exercise(
                uid: UUID().uuidString,
                name: trimmed,
                district: district,
                category: category,
                equipment: equipment,
                goals: orderedGoals,
                instructions: trimmedInstructions,
                symbol: symbol,
                mode: mode,
                seconds: max(5, seconds),
                reps: max(1, reps),
                rest: max(0, rest),
                isCustom: true,
                gifData: gifData,
                technique: technique.trimmingCharacters(in: .whitespacesAndNewlines),
                mistakes: mistakes.trimmingCharacters(in: .whitespacesAndNewlines),
                breathing: breathing.trimmingCharacters(in: .whitespacesAndNewlines),
                easierText: easierText.trimmingCharacters(in: .whitespacesAndNewlines),
                harderText: harderText.trimmingCharacters(in: .whitespacesAndNewlines)
            )
            modelContext.insert(exercise)
        }

        try? modelContext.save()
        dismiss()
    }

    private func deleteExercise() {
        guard let existing else { return }
        modelContext.delete(existing)
        try? modelContext.save()
        dismiss()
    }

    private static let symbols = [
        "figure.walk", "figure.run", "figure.flexibility", "figure.core.training",
        "figure.strengthtraining.functional", "figure.strengthtraining.traditional",
        "figure.pilates", "figure.yoga", "figure.cooldown", "figure.mind.and.body",
        "figure.arms.open", "figure.step.training", "figure.roll", "dumbbell.fill",
        "hand.raised.fill", "heart.fill", "bolt.heart", "shield.lefthalf.filled",
        "flame.fill", "leaf.fill", "arrow.clockwise", "arrow.up.and.down",
        "circle.dashed", "waveform.path.ecg"
    ]
}
