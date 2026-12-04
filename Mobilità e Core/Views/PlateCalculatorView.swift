//
//  PlateCalculatorView.swift
//  Mobilità e Core
//
//  I dischi da mettere sul bilanciere e il massimo stimato.
//

import SwiftUI

/// Il calcolo dei dischi: quanti chili per lato per arrivare al peso, e la stima
/// del massimo per una ripetizione con le percentuali che ci stanno. Il peso
/// scelto torna nella scheda, serie e recuperi restano quelli che hai.
struct PlateCalculatorView: View {
    @Environment(\.dismiss) private var dismiss

    @Binding var weight: Double

    @State private var target: Double
    @State private var bar: BarType
    @State private var available = Set(PlateCalculator.plates)
    @State private var effortWeight = 0.0
    @State private var effortReps = 5
    @State private var effortRIR = 0

    init(weight: Binding<Double>, bar: BarType = .olimpico) {
        _weight = weight
        _target = State(initialValue: weight.wrappedValue > 0 ? weight.wrappedValue : 40)
        _bar = State(initialValue: bar)
        _effortWeight = State(initialValue: weight.wrappedValue > 0 ? weight.wrappedValue : 40)
    }

    var body: some View {
        Form {
            loadSection
            resultSection
            maxSection
            stepsSection
        }
        .navigationTitle("Calcola i dischi")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Fatto") { dismiss() }
                    .fontWeight(.semibold)
            }
        }
    }

    private var result: (plates: [Double], leftover: Double) {
        PlateCalculator.loads(for: target, bar: bar, available: available)
    }

    private var total: Double {
        PlateCalculator.total(result.plates, bar: bar)
    }

    private var estimation: Double {
        PlateCalculator.oneMax(weight: effortWeight, reps: effortReps, rir: effortRIR)
    }

    // MARK: - Il peso da caricare

    private var loadSection: some View {
        Section {
            Stepper(value: $target, in: 0...400, step: 2.5) {
                HStack(spacing: 8) {
                    Text("Peso")
                    Spacer(minLength: 8)
                    Text("\(BlockPlan.formattedWeight(target)) kg")
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }
            }

            Picker("Bilanciere", selection: $bar) {
                ForEach(BarType.allCases) { type in
                    Text(type.title).tag(type)
                }
            }

            FlowLayout(spacing: 8) {
                ForEach(PlateCalculator.plates, id: \.self) { plate in
                    FilterChip(
                        text: "\(BlockPlan.formattedWeight(plate)) kg",
                        isSelected: available.contains(plate),
                        tint: Palette.indigo
                    ) {
                        toggle(plate)
                    }
                }
            }
            .padding(.vertical, 4)
        } header: {
            Text("Sul bilanciere")
        } footer: {
            Text("Togli i dischi che non hai: il calcolo usa solo quelli che restano. Il calcolo è solo per il peso, serie e recuperi restano quelli della scheda.")
        }
    }

    private func toggle(_ plate: Double) {
        if available.contains(plate) {
            available.remove(plate)
        } else {
            available.insert(plate)
        }
    }

    // MARK: - I dischi

    private var resultSection: some View {
        Section {
            LabeledContent("Per lato", value: PlateCalculator.platesText(result.plates))
                .font(.subheadline)

            LabeledContent(
                "Totale con il bilanciere",
                value: "\(BlockPlan.formattedWeight(total)) kg"
            )
            .font(.subheadline)

            if result.leftover > 0.01 {
                Text("Restano fuori \(BlockPlan.formattedWeight(result.leftover)) kg: con questi dischi il peso non si raggiunge.")
                    .font(.footnote)
                    .foregroundStyle(Palette.orange)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Button {
                weight = total
                dismiss()
            } label: {
                Label("Usa questo peso", systemImage: "checkmark")
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .buttonBorderShape(.capsule)
            .tint(Palette.accent)
            .disabled(total <= 0)
        } header: {
            Text("I dischi")
        }
    }

    // MARK: - Massimo per una ripetizione

    private var maxSection: some View {
        Section {
            Stepper(value: $effortWeight, in: 0...400, step: 2.5) {
                HStack(spacing: 8) {
                    Text("Peso sollevato")
                    Spacer(minLength: 8)
                    Text("\(BlockPlan.formattedWeight(effortWeight)) kg")
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }
            }

            Stepper("Ripetizioni: \(effortReps)", value: $effortReps, in: 1...20)

            Stepper("Ripetizioni in riserva: \(effortRIR)", value: $effortRIR, in: 0...5)

            LabeledContent(
                "Massimo stimato",
                value: PlateCalculator.oneMaxText(estimation)
            )
            .font(.headline)
        } header: {
            Text("Massimo per una ripetizione")
        } footer: {
            Text("Stima di Epley, peso × (1 + ripetizioni / 30): è una stima, non una prova massimale. Le ripetizioni in riserva contano come ripetizioni che avresti potuto fare.")
        }
    }

    // MARK: - Percentuali

    private var stepsSection: some View {
        Section {
            ForEach(PlateCalculator.steps) { step in
                LabeledContent(
                    "\(step.percent)%",
                    value: "\(BlockPlan.formattedWeight(estimation * Double(step.percent) / 100)) kg · \(step.reps) rip"
                )
                .font(.subheadline)
                .monospacedDigit()
            }
        } header: {
            Text("Percentuali del massimo")
        } footer: {
            Text("Il massimo stimato viene dal peso qui sopra: cambia quel peso e le percentuali si aggiornano.")
        }
    }
}
