//
//  MovementScreenView.swift
//  Mobilità e Core
//

import SwiftData
import SwiftUI

/// La valutazione del movimento: cinque test, il punteggio e il piano di quattro settimane.
struct MovementScreenView: View {
    @Query private var workouts: [Workout]

    @AppStorage("movementScreenScores") private var storedScores = ""
    @AppStorage("movementScreenTimestamp") private var storedTimestamp = 0.0

    @State private var scores = Array(repeating: 0, count: MovementScreen.tests.count)
    @State private var history: [MovementScreenRecord] = []

    private var isComplete: Bool { MovementScreen.isComplete(scores) }

    /// "7 punti in più rispetto a quattro settimane fa", se c'è la volta prima.
    private var comparison: String? {
        guard let previous = MovementScreenHistory.previous() else { return nil }
        return MovementScreenHistory.changeText(from: previous, to: scores)
    }

    private var needsRetest: Bool {
        MovementScreen.needsRetest(storedTimestamp)
    }

    private var score: Int { MovementScreen.score(scores) }

    /// Le schede predefinite che lavorano sulle zone da allenare.
    private var suggestions: [Workout] {
        let presets = workouts.filter { $0.isPreset }
        let districts = MovementScreen.weakest(scores).map { $0.district }
        let matching = presets.filter { workout in
            workout.blocks.contains { districts.contains($0.district) }
        }
        return Array((matching + presets).prefix(2))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                intro

                ForEach(Array(MovementScreen.tests.enumerated()), id: \.element.id) { index, test in
                    testCard(test, index: index)
                }

                if isComplete {
                    resultCard
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 28)
        }
        .background(Palette.background)
        .navigationTitle("Valutazione")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            scores = MovementScreen.scores(from: storedScores)
            history = MovementScreenHistory.load()
        }
        .onChange(of: storedTimestamp) { _, _ in
            history = MovementScreenHistory.load()
        }
    }

    // MARK: - Introduzione

    private var intro: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                IconBadge(symbol: "figure.mind.and.body", tint: Palette.indigo, size: 42)

                VStack(alignment: .leading, spacing: 2) {
                    Text("Come si muove il tuo corpo")
                        .font(.title3.bold())
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer(minLength: 0)
            }

            Text("Cinque prove, una per zona: segna da «non riesco» a «facile». Il punteggio dice da dove ripartire, non se sei bravo; è utile rifarlo ogni quattro settimane.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            if needsRetest, let date = MovementScreen.date(from: storedTimestamp) {
                Text("L'ultima valutazione è del \(date.formatted(date: .abbreviated, time: .omitted)) e sono passate più di quattro settimane: rifai i cinque test e guarda se il punteggio è salito.")
                    .font(.footnote)
                    .foregroundStyle(Palette.orange)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private var subtitle: String {
        guard let date = MovementScreen.date(from: storedTimestamp) else {
            return "Cinque test, due minuti"
        }
        return "Ultima volta il \(date.formatted(date: .abbreviated, time: .omitted))"
    }

    // MARK: - Test

    private func testCard(_ test: MovementTest, index: Int) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                IconBadge(symbol: test.symbol, tint: Palette.teal, size: 38)

                VStack(alignment: .leading, spacing: 2) {
                    Text(test.title)
                        .font(.headline)
                    Text(test.district.title)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer(minLength: 0)

                Text("\(index + 1) di \(MovementScreen.tests.count)")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
                    .monospacedDigit()
            }

            Text(test.instruction)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: 6) {
                ForEach(1...5, id: \.self) { value in
                    Button {
                        scores[index] = scores[index] == value ? 0 : value
                        storedScores = MovementScreen.stored(scores)
                        if MovementScreen.isComplete(scores) {
                            storedTimestamp = Date().timeIntervalSince1970
                            MovementScreenHistory.record(scores)
                        }
                    } label: {
                        Text(MovementScreen.label(for: value))
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(scores[index] == value ? Color.white : Color.secondary)
                            .frame(maxWidth: .infinity)
                            .frame(height: 36)
                            .background(
                                scores[index] == value ? Palette.accent : Palette.inset,
                                in: RoundedRectangle(cornerRadius: 10, style: .continuous)
                            )
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("\(test.title): \(MovementScreen.label(for: value))")
                }
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    // MARK: - Risultato

    private var resultCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                Text("Il tuo punteggio")
                    .font(.title3.bold())

                Spacer(minLength: 0)

                Text("\(score) su 100")
                    .font(.headline)
                    .monospacedDigit()
                    .foregroundStyle(scoreTint)
            }

            ForEach(MovementScreen.tests) { test in
                zoneBar(test)
            }

            if let comparison {
                Label(comparison, systemImage: "chart.line.uptrend.xyaxis")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Palette.accent)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if !history.isEmpty {
                Text("Valutazioni salvate: \(history.count) (l'ultima il \(history[history.count - 1].date.formatted(date: .abbreviated, time: .omitted))).")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Text(MovementScreen.advice(scores))
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            Button {
                restart()
            } label: {
                Label("Ripeti i test", systemImage: "arrow.clockwise")
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .controlSize(.large)
            .buttonBorderShape(.capsule)
            .tint(Palette.accent)

            if !suggestions.isEmpty {
                VStack(spacing: 0) {
                    ForEach(Array(suggestions.enumerated()), id: \.element.uid) { index, workout in
                        NavigationLink {
                            WorkoutDetailView(workout: workout)
                        } label: {
                            HStack(spacing: 12) {
                                IconBadge(symbol: workout.goal.symbol, tint: workout.goal.tint, size: 38)

                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Da cui partire")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                    Text(workout.title)
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(.primary)
                                }

                                Spacer(minLength: 6)

                                Image(systemName: "chevron.right")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.tertiary)
                            }
                            .padding(.vertical, 10)
                        }
                        .buttonStyle(.plain)

                        if index < suggestions.count - 1 {
                            Divider()
                                .padding(.leading, 50)
                        }
                    }
                }
            }

            ShareLink(item: MovementScreen.summary(scores)) {
                Label("Condividi", systemImage: "square.and.arrow.up")
                    .font(.subheadline.weight(.semibold))
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private func zoneBar(_ test: MovementTest) -> some View {
        let index = MovementScreen.tests.firstIndex { $0.id == test.id } ?? 0
        let rating = index < scores.count ? scores[index] : 0

        return HStack(spacing: 10) {
            Text(test.district.title)
                .font(.caption.weight(.semibold))
                .frame(width: 76, alignment: .leading)

            Capsule()
                .fill(Palette.teal.opacity(0.18))
                .frame(height: 8)
                .overlay(alignment: .leading) {
                    GeometryReader { proxy in
                        Capsule()
                            .fill(barTint(rating))
                            .frame(width: proxy.size.width * Double(rating) / 5)
                    }
                }

            Text("\(rating)/5")
                .font(.caption2)
                .foregroundStyle(.secondary)
                .monospacedDigit()
                .frame(width: 28, alignment: .trailing)
        }
    }

    /// Svuota i punteggi per rifare i cinque test: lo storico resta.
    private func restart() {
        scores = Array(repeating: 0, count: MovementScreen.tests.count)
        storedScores = ""
    }

    private func barTint(_ rating: Int) -> Color {
        if rating <= 2 { return Palette.orange }
        if rating <= 3 { return Palette.amber }
        return Palette.green
    }

    private var scoreTint: Color {
        if score < 45 { return Palette.orange }
        if score < 70 { return Palette.amber }
        return Palette.green
    }
}
