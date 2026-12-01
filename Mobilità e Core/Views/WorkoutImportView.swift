//
//  WorkoutImportView.swift
//  Mobilità e Core
//

import SwiftData
import SwiftUI

/// Anteprima di una scheda arrivata da un file, prima di aggiungerla alle proprie.
struct WorkoutImportView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Exercise.name) private var exercises: [Exercise]

    let data: Data
    let fileName: String

    @State private var result: WorkoutTransfer.Result?
    @State private var failure: String?
    @State private var imported = false
    @State private var didLoad = false

    private var accent: Color {
        result?.goal.tint ?? Palette.accent
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    if let failure {
                        failureCard(failure)
                    } else if imported, let result {
                        successCard(result)
                    } else if let result {
                        heroCard(result)
                        chipsRow(result)
                        if result.skippedCount > 0 {
                            skippedCard(result)
                        }
                        blocksSection(result)
                    } else {
                        ProgressView()
                            .frame(maxWidth: .infinity)
                            .padding(.top, 70)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 24)
            }
            .background(Palette.background)
            .navigationTitle(imported ? "Importata" : "Importa scheda")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        dismiss()
                    } label: {
                        Text(imported ? "Chiudi" : "Annulla")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Palette.accent)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 6)
                            .background(Palette.accent.opacity(0.12), in: Capsule())
                    }
                }
            }
            .safeAreaInset(edge: .bottom) { bottomBar }
            .task { load() }
        }
    }

    // MARK: - Testata

    private func heroCard(_ result: WorkoutTransfer.Result) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(accent.opacity(0.12))
                    Image(systemName: "square.and.arrow.down.on.square")
                        .font(.system(size: 25, weight: .semibold))
                        .foregroundStyle(accent)
                }
                .frame(width: 58, height: 58)

                VStack(alignment: .leading, spacing: 3) {
                    Text("DA IMPORTARE")
                        .font(.caption2.weight(.bold))
                        .kerning(0.9)
                        .foregroundStyle(accent)
                    Text(result.title)
                        .font(.title2.bold())
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer()
            }

            if !result.subtitle.isEmpty {
                Text(result.subtitle)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            HStack(spacing: 8) {
                TagChip(text: result.goal.title, tint: accent)
                if let sport = result.sport {
                    TagChip(text: "Pacchetto \(sport.title.lowercased())", tint: sport.tint)
                }
            }

            Label(fileName.isEmpty ? "File della scheda" : fileName, systemImage: "doc.text")
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(alignment: .topTrailing) {
            Image(systemName: "arrow.down.doc")
                .font(.system(size: 76, weight: .ultraLight))
                .foregroundStyle(accent.opacity(0.07))
                .padding(.top, 6)
                .padding(.trailing, 10)
                .allowsHitTesting(false)
        }
    }

    private func chipsRow(_ result: WorkoutTransfer.Result) -> some View {
        let sets = result.blocks.reduce(0) { $0 + $1.sets }
        let seconds = result.blocks.reduce(0) { $0 + 5 + $1.estimatedSeconds }
        let minutes = max(5, Int((Double(seconds) / 60.0).rounded()))

        return FlowLayout(spacing: 8) {
            TagChip(text: "\(result.importedCount) esercizi", tint: accent)
            TagChip(text: "\(sets) serie", tint: accent)
            TagChip(text: "~\(minutes) min", tint: accent)
        }
    }

    private func skippedCard(_ result: WorkoutTransfer.Result) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.subheadline)
                    .foregroundStyle(Palette.orange)
                Text(
                    result.skippedCount == 1
                        ? "1 esercizio non è in libreria"
                        : "\(result.skippedCount) esercizi non sono in libreria"
                )
                .font(.subheadline.weight(.semibold))
                Spacer()
            }

            Text("Verranno saltati: la scheda importa \(result.importedCount) esercizi su \(result.totalBlocks).")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            FlowLayout(spacing: 6) {
                ForEach(result.skippedNames, id: \.self) { name in
                    TagChip(text: name, tint: Palette.orange)
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.orange.opacity(0.10), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private func blocksSection(_ result: WorkoutTransfer.Result) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Anteprima")
                .font(.headline)
                .padding(.top, 2)

            ForEach(Phase.allCases) { phase in
                let blocks = result.blocks.filter { $0.phase == phase }
                if !blocks.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        PhaseHeader(phase: phase, count: blocks.count)

                        VStack(spacing: 0) {
                            ForEach(Array(blocks.enumerated()), id: \.element.id) { index, block in
                                row(block)

                                if index < blocks.count - 1 {
                                    Divider()
                                        .padding(.leading, 58)
                                }
                            }
                        }
                        .background(Palette.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                    }
                }
            }
        }
    }

    private func row(_ block: BlockPlan) -> some View {
        HStack(spacing: 14) {
            IconBadge(symbol: block.symbol, tint: block.phase.color, size: 40)

            VStack(alignment: .leading, spacing: 3) {
                Text(block.name)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                Text(block.detailText)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
    }

    private func failureCard(_ message: String) -> some View {
        VStack(spacing: 12) {
            Image(systemName: "doc.questionmark")
                .font(.system(size: 46, weight: .light))
                .foregroundStyle(Palette.orange)
            Text("Importazione non riuscita")
                .font(.headline)
            Text(message)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(26)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .padding(.top, 24)
    }

    private func successCard(_ result: WorkoutTransfer.Result) -> some View {
        VStack(spacing: 12) {
            Image(systemName: "checkmark.seal.fill")
                .font(.system(size: 54))
                .foregroundStyle(Palette.accent)
            Text("Scheda importata")
                .font(.title2.bold())
            Text("\(result.title) è tra le tue schede con \(result.importedCount) esercizi.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 34)
        .padding(.horizontal, 18)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .padding(.top, 24)
    }

    // MARK: - Barra in basso

    @ViewBuilder
    private var bottomBar: some View {
        if failure != nil {
            closeBar(title: "Chiudi")
        } else if imported {
            closeBar(title: "Fine")
        } else if let result {
            VStack(spacing: 8) {
                Button {
                    importWorkout(result)
                } label: {
                    Label("Importa \(result.importedCount) esercizi", systemImage: "square.and.arrow.down")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 4)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .buttonBorderShape(.capsule)
                .tint(accent)

                Text(
                    result.skippedCount == 0
                        ? "La scheda viene aggiunta alle tue schede personali."
                        : "Gli esercizi non in libreria vengono saltati."
                )
                .font(.caption2)
                .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 20)
            .padding(.top, 10)
            .padding(.bottom, 6)
            .background(.bar)
        }
    }

    private func closeBar(title: String) -> some View {
        Button {
            dismiss()
        } label: {
            Text(title)
                .font(.headline)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 4)
        }
        .buttonStyle(.borderedProminent)
        .controlSize(.large)
        .buttonBorderShape(.capsule)
        .tint(Palette.accent)
        .padding(.horizontal, 20)
        .padding(.top, 10)
        .padding(.bottom, 6)
        .background(.bar)
    }

    // MARK: - Azioni

    private func load() {
        guard !didLoad else { return }
        didLoad = true

        do {
            result = try WorkoutTransfer.parse(data: data, exercises: exercises)
        } catch {
            failure = (error as? LocalizedError)?.errorDescription ?? "Non riesco a leggere questo file."
        }
    }

    private func importWorkout(_ result: WorkoutTransfer.Result) {
        let workout = Workout(
            title: result.title,
            subtitle: result.subtitle.isEmpty ? "Importata da un file" : result.subtitle,
            focus: result.focus.isEmpty ? result.goal.tagline : result.focus,
            goal: result.goal,
            isPreset: false,
            blocks: result.blocks,
            sport: result.sport,
            isCircuit: result.isCircuit,
            rounds: result.rounds,
            roundRestSeconds: result.roundRest
        )

        modelContext.insert(workout)
        try? modelContext.save()

        withAnimation(.snappy) {
            imported = true
        }
    }
}
