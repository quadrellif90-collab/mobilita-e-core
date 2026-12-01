//
//  ExerciseComparisonView.swift
//  Mobilità e Core
//

import Charts
import SwiftData
import SwiftUI

struct ExerciseComparisonView: View {
    @Environment(\.dismiss) private var dismiss

    @Query(sort: \Exercise.name) private var exercises: [Exercise]
    @Query(sort: \WorkoutSession.startedAt, order: .reverse) private var sessions: [WorkoutSession]

    @State private var firstUID: String?
    @State private var secondUID: String?
    @State private var shareItem: ShareItem?

    private struct ShareItem: Identifiable {
        let text: String
        var id: Int { text.count }
    }

    init(initialFirst: Exercise? = nil) {
        _firstUID = State(initialValue: initialFirst?.uid)
    }

    // MARK: - Dati

    private var secondExercise: Exercise? {
        if let secondUID, let found = exercises.first(where: { $0.uid == secondUID }) {
            return found
        }

        return exercises.first { $0.uid != firstUID }
    }

    private var firstExercise: Exercise? {
        if let firstUID, let found = exercises.first(where: { $0.uid == firstUID }) {
            return found
        }

        return exercises.first { $0.uid != secondExercise?.uid }
    }

    private var comparison: ExerciseComparison? {
        guard let first = firstExercise, let second = secondExercise else { return nil }
        return ExerciseComparisonBuilder.make(first: first, second: second, sessions: sessions)
    }

    // MARK: - Vista

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    if let comparison {
                        selectorCard
                        bestCard(comparison)
                        chartCard(comparison)
                        onlyCard(comparison)
                    } else {
                        EmptyStateView(
                            title: "Nessun esercizio",
                            message: "Servono almeno due esercizi nella Libreria per confrontarli.",
                            symbol: "arrow.left.and.right"
                        )
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 28)
            }
            .background(Palette.background)
            .navigationTitle("Confronta")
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
                        if let comparison {
                            shareItem = ShareItem(text: comparison.shareText)
                        }
                    } label: {
                        Text("Condividi")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 6)
                            .background(Palette.accent, in: Capsule())
                    }
                    .disabled(comparison == nil)
                }
            }
            .sheet(item: $shareItem) { item in
                ShareSheet(items: [item.text])
            }
        }
    }

    // MARK: - Scelta

    private var selectorCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Seleziona gli esercizi")
                .font(.title3.bold())

            HStack(spacing: 10) {
                exercisePill(firstExercise, isFirst: true) { firstUID = $0 }
                exercisePill(secondExercise, isFirst: false) { secondUID = $0 }
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private func exercisePill(_ exercise: Exercise?, isFirst: Bool, action: @escaping (String) -> Void) -> some View {
        let tint = isFirst ? Palette.teal : Palette.orange

        return Menu {
            ForEach(exercises) { option in
                Button(option.name) { action(option.uid) }
            }
        } label: {
            HStack(spacing: 10) {
                IconBadge(symbol: exercise?.symbol ?? "figure.flexibility", tint: tint, size: 40)

                Text(exercise?.name ?? "Scegli")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)

                Spacer(minLength: 2)

                Image(systemName: "chevron.down")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(tint)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity)
            .background(tint.opacity(0.10), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
    }

    // MARK: - Il meglio

    private func bestCard(_ comparison: ExerciseComparison) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Il meglio")
                .font(.title3.bold())

            HStack(spacing: 10) {
                bestTile(comparison.first, tint: Palette.teal)
                bestTile(comparison.second, tint: Palette.orange)
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private func bestTile(_ exercise: ComparedExercise, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(exercise.name.uppercased())
                .font(.caption2.weight(.semibold))
                .kerning(0.6)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .foregroundStyle(tint.opacity(0.85))

            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(exercise.bestText)
                    .font(.system(size: 32, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)

                Text(exercise.unitText)
                    .font(.subheadline.weight(.semibold))
            }
            .foregroundStyle(tint)

            Text(exercise.totalsText)
                .font(.caption)
                .foregroundStyle(.secondary)
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(tint.opacity(0.10), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    // MARK: - Ultime otto volte

    private func chartCard(_ comparison: ExerciseComparison) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text("Ultime otto volte")
                    .font(.title3.bold())

                Spacer(minLength: 6)

                legend(name: comparison.first.name, tint: Palette.teal)
                legend(name: comparison.second.name, tint: Palette.orange)
            }

            if comparison.points.isEmpty {
                Text("Il grafico compare dopo le prime esecuzioni in una scheda.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            } else {
                chart(comparison)
            }

            HStack(spacing: 6) {
                Image(systemName: "info.circle")
                    .font(.caption)
                Text("Il confronto usa le sessioni in storico.")
                    .font(.caption)
            }
            .foregroundStyle(.secondary)
            .padding(.top, 2)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private func legend(name: String, tint: Color) -> some View {
        HStack(spacing: 4) {
            Circle()
                .fill(tint)
                .frame(width: 8, height: 8)
            Text(name)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
    }

    private func chart(_ comparison: ExerciseComparison) -> some View {
        Chart {
            ForEach(comparison.points) { point in
                BarMark(
                    x: .value("Volta", ExerciseComparisonBuilder.dayText(point.date)),
                    y: .value("Valore", point.firstValue)
                )
                .foregroundStyle(Palette.teal)
                .position(by: .value("Esercizio", "primo"))
                .cornerRadius(3)

                BarMark(
                    x: .value("Volta", ExerciseComparisonBuilder.dayText(point.date)),
                    y: .value("Valore", point.secondValue)
                )
                .foregroundStyle(Palette.orange)
                .position(by: .value("Esercizio", "secondo"))
                .cornerRadius(3)
            }
        }
        .chartYAxis {
            AxisMarks(position: .leading) { _ in
                AxisGridLine()
                    .foregroundStyle(Color.primary.opacity(0.06))
                AxisValueLabel()
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(height: 200)
    }

    // MARK: - Una volta sola

    private func onlyCard(_ comparison: ExerciseComparison) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Quando è stato fatto uno solo")
                .font(.headline)

            if comparison.onlyDays.isEmpty {
                Text("Sono sempre stati fatti insieme, oppure mancano esecuzioni.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(comparison.onlyDays.enumerated()), id: \.offset) { index, day in
                        HStack(spacing: 10) {
                            Text(ExerciseComparisonBuilder.dayText(day.date))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .frame(width: 58, alignment: .leading)

                            Text(day.name)
                                .font(.subheadline.weight(.semibold))
                                .lineLimit(1)

                            Spacer(minLength: 6)

                            Text(day.isFirst ? "Primo" : "Secondo")
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(day.isFirst ? Palette.teal : Palette.orange)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(
                                    (day.isFirst ? Palette.teal : Palette.orange).opacity(0.12),
                                    in: Capsule()
                                )
                        }
                        .padding(.vertical, 9)

                        if index < comparison.onlyDays.count - 1 {
                            Divider()
                        }
                    }
                }
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }
}
