//
//  BlockSettingsView.swift
//  Mobilità e Core
//

import SwiftUI

struct BlockSettingsView: View {
    @Environment(\.dismiss) private var dismiss

    private let original: BlockPlan
    private let onSave: (BlockPlan) -> Void
    private let onDelete: () -> Void

    @State private var sets: Int
    @State private var mode: ExerciseMode
    @State private var reps: Int
    @State private var seconds: Int
    @State private var rest: Int
    @State private var equipment: Equipment
    @State private var weight: Double

    init(block: BlockPlan, onSave: @escaping (BlockPlan) -> Void, onDelete: @escaping () -> Void) {
        original = block
        self.onSave = onSave
        self.onDelete = onDelete
        _sets = State(initialValue: max(1, block.sets))
        _mode = State(initialValue: block.mode)
        _reps = State(initialValue: max(1, block.reps))
        _seconds = State(initialValue: max(5, block.workSeconds))
        _rest = State(initialValue: max(0, block.restSeconds))
        _equipment = State(initialValue: block.equipment)
        _weight = State(initialValue: block.weightKg > 0 ? block.weightKg : 8)
    }

    private var updated: BlockPlan {
        var block = original
        block.sets = max(1, sets)
        block.mode = mode
        block.reps = max(1, reps)
        block.workSeconds = max(5, seconds)
        block.restSeconds = max(0, rest)
        block.equipment = equipment
        block.weightKg = equipment.usesWeight ? max(0, weight) : 0
        return block
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack(spacing: 12) {
                        IconBadge(symbol: original.symbol, tint: original.phase.color, size: 40)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(original.name)
                                .font(.subheadline.weight(.semibold))
                            Text(original.phase.title)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.vertical, 2)
                }

                Section("Parametri") {
                    Picker("Modalità", selection: $mode) {
                        ForEach(ExerciseMode.allCases) { item in
                            Text(item.title).tag(item)
                        }
                    }
                    .pickerStyle(.segmented)

                    Stepper("Serie: \(sets)", value: $sets, in: 1...10)

                    if mode == .reps {
                        Stepper("Ripetizioni: \(reps)", value: $reps, in: 1...50)
                    } else {
                        Stepper("Durata: \(seconds) s", value: $seconds, in: 5...180, step: 5)
                    }

                    Stepper("Recupero: \(rest) s", value: $rest, in: 0...180, step: 5)
                }

                Section("Attrezzatura") {
                    Picker("Attrezzo", selection: $equipment) {
                        ForEach(Equipment.allCases) { item in
                            Text(item.title).tag(item)
                        }
                    }

                    if equipment.usesWeight {
                        HStack {
                            Text("Peso")
                            Spacer()
                            TextField("0", value: $weight, format: .number)
                                .keyboardType(.decimalPad)
                                .multilineTextAlignment(.trailing)
                                .frame(width: 80)
                            Text("kg")
                                .foregroundStyle(.secondary)
                        }

                        NavigationLink {
                            PlateCalculatorView(weight: $weight)
                        } label: {
                            Label("Calcola i dischi", systemImage: "circle.grid.3x3")
                                .font(.subheadline.weight(.semibold))
                        }
                    }
                }

                Section {
                    Label(updated.detailText, systemImage: "list.bullet.rectangle")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                Section {
                    Button(role: .destructive) {
                        onDelete()
                        dismiss()
                    } label: {
                        Label("Rimuovi esercizio", systemImage: "trash")
                    }
                }
            }
            .navigationTitle("Imposta l'esercizio")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Annulla") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Fatto") {
                        onSave(updated)
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
        }
    }
}
