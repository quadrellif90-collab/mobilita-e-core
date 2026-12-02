//
//  ConsistencyView.swift
//  Mobilità e Core
//

import SwiftData
import SwiftUI
import UIKit

/// La costanza: giorni di fila, record e i dodici mesi in quadratini.
struct ConsistencyView: View {
    @Query(sort: \WorkoutSession.startedAt, order: .reverse) private var sessions: [WorkoutSession]

    @State private var shareItem: ShareItem?

    private struct ShareItem: Identifiable {
        let id = UUID()
        let items: [Any]
    }

    private var current: Int { Consistency.streak(sessions: sessions) }
    private var best: Int { Consistency.bestStreak(sessions: sessions) }
    private var activeDays: Int { Consistency.activeDays(sessions: sessions).count }
    private var weeks: [ConsistencyWeek] { Consistency.weeks(sessions: sessions) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                headerCard
                heatmapCard
                legend
                shareButton
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 28)
        }
        .background(Palette.background)
        .navigationTitle("La costanza")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $shareItem) { item in
            ShareSheet(items: item.items)
        }
    }

    // MARK: - Numeri

    private var headerCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                StatTile(value: "\(current)", label: "giorni di fila")
                StatTile(value: "\(best)", label: "record")
                StatTile(value: "\(activeDays)", label: "giorni in tutto")
            }

            Text(headerText)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private var headerText: String {
        if activeDays == 0 {
            return "Completa un allenamento e il primo quadratino si accende: la costanza conta i giorni, non le sessioni perfette."
        }
        if current == 0 {
            return "La serie si è fermata: due minuti di mobilità bastano per riaccenderla oggi."
        }
        if current >= best, best > 1 {
            return "È il tuo record: se oggi ti muovi, la serie continua."
        }
        return "Ti mancano \(best - current) giorni per il record."
    }

    // MARK: - Quadratini

    private var heatmapCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Gli ultimi dodici mesi")
                    .font(.headline)

                Spacer(minLength: 8)

                Text("\(sessions.count) sessioni")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .top, spacing: 3) {
                    ForEach(weeks) { week in
                        VStack(alignment: .leading, spacing: 3) {
                            Text(week.month ?? " ")
                                .font(.system(size: 8, weight: .semibold))
                                .foregroundStyle(.secondary)
                                .frame(height: 10, alignment: .leading)

                            ForEach(Array(week.days.enumerated()), id: \.offset) { _, day in
                                RoundedRectangle(cornerRadius: 2, style: .continuous)
                                    .fill(tint(for: day))
                                    .frame(width: 8, height: 8)
                            }
                        }
                    }
                }
                .padding(.vertical, 2)
            }
            .scrollBounceBehavior(.basedOnSize)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Quadratini degli ultimi dodici mesi")
            .accessibilityValue("\(activeDays) giorni allenati, serie attuale \(current) giorni")

            Text("Tocca il grafico per condividerlo come immagine.")
                .font(.caption2)
                .foregroundStyle(.tertiary)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private var legend: some View {
        HStack(spacing: 6) {
            Text("Meno")
                .font(.caption2)
                .foregroundStyle(.secondary)

            ForEach(0...4, id: \.self) { level in
                RoundedRectangle(cornerRadius: 2, style: .continuous)
                    .fill(tint(forLevel: level))
                    .frame(width: 10, height: 10)
            }

            Text("Più")
                .font(.caption2)
                .foregroundStyle(.secondary)

            Spacer(minLength: 0)

            Text("minuti al giorno")
                .font(.caption2)
                .foregroundStyle(.tertiary)
        }
    }

    private func tint(for day: ConsistencyDay?) -> Color {
        guard let day else { return .clear }
        return tint(forLevel: day.level)
    }

    private func tint(forLevel level: Int) -> Color {
        switch level {
        case 1: return Palette.teal.opacity(0.3)
        case 2: return Palette.teal.opacity(0.55)
        case 3: return Palette.teal.opacity(0.8)
        case 4: return Palette.teal
        default: return Color.primary.opacity(0.07)
        }
    }

    // MARK: - Condivisione

    private var shareButton: some View {
        Button {
            shareImage()
        } label: {
            Label("Condividi come immagine", systemImage: "square.and.arrow.up")
                .font(.headline)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 6)
        }
        .buttonStyle(.borderedProminent)
        .controlSize(.large)
        .buttonBorderShape(.capsule)
        .tint(Palette.accent)
        .disabled(activeDays == 0)
    }

    /// Disegna il riquadro da condividere e lo salva come immagine.
    private func shareImage() {
        let card = ConsistencyShareCard(
            current: current,
            best: best,
            activeDays: activeDays,
            weeks: weeks
        )
        .frame(width: 360)

        let renderer = ImageRenderer(content: card)
        renderer.scale = 3

        guard let image = renderer.uiImage,
              let data = image.pngData() else { return }

        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("MobilitaECore-Costanza.png")

        do {
            try data.write(to: url, options: .atomic)
            shareItem = ShareItem(items: [url])
        } catch {
            shareItem = ShareItem(items: [Consistency.summary(sessions: sessions)])
        }
    }
}

/// Il riquadro della costanza da condividere come immagine.
private struct ConsistencyShareCard: View {
    let current: Int
    let best: Int
    let activeDays: Int
    let weeks: [ConsistencyWeek]

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 8) {
                Image(systemName: "flame.fill")
                    .font(.subheadline)
                    .foregroundStyle(Palette.teal)

                Text("LA MIA COSTANZA")
                    .font(.caption.weight(.bold))
                    .kerning(1.2)
                    .foregroundStyle(Palette.teal)

                Spacer(minLength: 0)

                Text("Mobilità e Core")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }

            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text("\(current)")
                    .font(.system(size: 46, weight: .bold, design: .rounded))
                    .foregroundStyle(Palette.teal)
                    .monospacedDigit()

                Text("giorni di fila")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                Spacer(minLength: 0)
            }

            HStack(spacing: 10) {
                stat(value: best, label: "record")
                stat(value: activeDays, label: "giorni allenati")
                stat(value: weeks.count, label: "settimane")
            }

            HStack(alignment: .top, spacing: 2) {
                ForEach(weeks) { week in
                    VStack(spacing: 2) {
                        ForEach(Array(week.days.enumerated()), id: \.offset) { _, day in
                            RoundedRectangle(cornerRadius: 1.5, style: .continuous)
                                .fill(tint(for: day))
                                .frame(width: 4, height: 4)
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Text("Un quadratino per giorno: più è pieno, più minuti hai lavorato.")
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.background)
    }

    private func stat(value: Int, label: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("\(value)")
                .font(.headline)
                .monospacedDigit()
            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func tint(for day: ConsistencyDay?) -> Color {
        guard let day else { return .clear }

        switch day.level {
        case 1: return Palette.teal.opacity(0.3)
        case 2: return Palette.teal.opacity(0.55)
        case 3: return Palette.teal.opacity(0.8)
        case 4: return Palette.teal
        default: return Color.primary.opacity(0.08)
        }
    }
}
