//
//  YearSummaryView.swift
//  Mobilità e Core
//

import SwiftData
import SwiftUI

struct YearSummaryView: View {
    @Environment(\.dismiss) private var dismiss

    @Query private var sessions: [WorkoutSession]
    @Query(sort: \Exercise.name) private var exercises: [Exercise]

    @State private var year = Calendar.current.component(.year, from: Date())
    @State private var shareItem: ShareItem?

    private struct ShareItem: Identifiable {
        let text: String
        var id: Int { text.count }
    }

    private var thisYear: Int {
        Calendar.current.component(.year, from: Date())
    }

    private var summary: YearSummary {
        YearSummary.make(year: year, sessions: sessions, exercises: exercises)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    headCard

                    if summary.sessions == 0 {
                        EmptyStateView(
                            title: "Nessuna sessione",
                            message: "Il riepilogo compare dopo qualche allenamento nel \(year).",
                            symbol: "calendar"
                        )
                    } else {
                        numbersCard
                        districtCard
                        recordsCard
                        achievementsCard

                        Text("Calcolato dalle sessioni in storico.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 28)
            }
            .background(Palette.background)
            .navigationTitle("Il tuo anno")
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
                        shareItem = ShareItem(text: summary.shareText)
                    } label: {
                        Text("Condividi")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 6)
                            .background(Palette.accent, in: Capsule())
                    }
                    .disabled(summary.sessions == 0)
                }
            }
            .sheet(item: $shareItem) { item in
                ShareSheet(items: [item.text])
            }
        }
    }

    // MARK: - Intestazione

    private var headCard: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .top, spacing: 10) {
                yearControl
                Spacer(minLength: 8)
                IconBadge(symbol: "calendar", tint: Palette.accent, size: 52)
            }

            Text(summary.sessionsText)
                .font(.system(size: 38, weight: .bold, design: .rounded))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.6)

            Text("\(summary.hours) ore di movimento")
                .font(.headline)
                .foregroundStyle(.secondary)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private var yearControl: some View {
        HStack(spacing: 4) {
            Button {
                year -= 1
            } label: {
                Image(systemName: "chevron.left")
                    .font(.footnote.weight(.bold))
                    .frame(width: 30, height: 30)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Anno prima")

            Text("\(year)")
                .font(.title3.weight(.semibold))
                .monospacedDigit()
                .foregroundStyle(.secondary)

            Button {
                year += 1
            } label: {
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.bold))
                    .frame(width: 30, height: 30)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .disabled(year >= thisYear)
            .opacity(year >= thisYear ? 0.3 : 1)
            .accessibilityLabel("Anno dopo")
        }
        .foregroundStyle(Palette.accent)
    }

    // MARK: - Numeri

    private var numbersCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("I tuoi numeri")
                .font(.title3.bold())

            HStack(spacing: 10) {
                numberTile(summary.reps.formatted(), label: "ripetizioni")
                numberTile(summary.sets.formatted(), label: "serie")
                numberTile("\(summary.activeDays)", label: "giorni attivi")
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private func numberTile(_ value: String, label: String) -> some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.system(size: 26, weight: .bold, design: .rounded))
                .foregroundStyle(Palette.accent)
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.6)

            Text(label)
                .font(.footnote)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .padding(.horizontal, 6)
        .background(Palette.accent.opacity(0.08), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    // MARK: - Distretto

    private var districtCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Distretto più allenato")
                .font(.title3.bold())

            if let district = summary.topDistrict {
                HStack(alignment: .center, spacing: 14) {
                    ZStack {
                        Circle()
                            .fill(Palette.green.opacity(0.12))

                        Image(systemName: district.symbol)
                            .font(.system(size: 30, weight: .regular))
                            .foregroundStyle(Palette.green)
                    }
                    .frame(width: 68, height: 68)

                    VStack(alignment: .leading, spacing: 8) {
                        Text(district.title)
                            .font(.title3.bold())

                        HStack(spacing: 10) {
                            GeometryReader { proxy in
                                ZStack(alignment: .leading) {
                                    Capsule()
                                        .fill(Color.primary.opacity(0.08))
                                    Capsule()
                                        .fill(Palette.accent)
                                        .frame(width: max(8, proxy.size.width * min(1, summary.districtShare)))
                                }
                            }
                            .frame(height: 10)

                            Text("\(summary.percent)% del tempo")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .monospacedDigit()
                                .fixedSize(horizontal: true, vertical: false)
                        }

                        if let bestMonth = summary.bestMonth {
                            Text("Mese migliore: \(YearSummary.monthName(bestMonth))")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                    }

                    Spacer(minLength: 0)
                }
            } else {
                Text("Nessun distretto registrato nell'anno.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    // MARK: - Record

    private var recordsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("I tuoi record")
                .font(.title3.bold())

            if summary.records.isEmpty {
                Text("Completa qualche esercizio: qui arrivano i tuoi record dell'anno.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(summary.records.enumerated()), id: \.offset) { index, record in
                        recordRow(record)

                        if index < summary.records.count - 1 {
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

    private func recordRow(_ record: YearRecordItem) -> some View {
        HStack(spacing: 12) {
            IconBadge(symbol: record.symbol, tint: record.category.tint, size: 44)

            Text(record.name)
                .font(.subheadline.weight(.semibold))
                .fixedSize(horizontal: false, vertical: true)

            Spacer(minLength: 8)

            VStack(alignment: .trailing, spacing: 2) {
                Text(record.valueText)
                    .font(.subheadline.weight(.semibold))
                    .monospacedDigit()
                Text(record.dateText)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 10)
    }

    // MARK: - Traguardi

    private var achievementsCard: some View {
        let items = Achievements.all(sessions: sessions)
        let unlocked = items.filter(\.isUnlocked).count

        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Traguardi")
                    .font(.title3.bold())

                Spacer(minLength: 8)

                Text("\(unlocked) di \(items.count)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }

            VStack(spacing: 0) {
                ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                    achievementRow(item)

                    if index < items.count - 1 {
                        Divider()
                            .padding(.leading, 46)
                    }
                }
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private func achievementRow(_ item: Achievement) -> some View {
        HStack(spacing: 12) {
            IconBadge(
                symbol: item.symbol,
                tint: item.isUnlocked ? Palette.amber : Color.secondary,
                size: 34
            )

            VStack(alignment: .leading, spacing: 2) {
                Text(item.title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(item.isUnlocked ? Color.primary : Color.secondary)

                Text(item.detail)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 6)

            Text(item.progress)
                .font(.caption2)
                .foregroundStyle(item.isUnlocked ? Palette.green : Color.secondary)
                .monospacedDigit()
        }
        .padding(.vertical, 9)
    }
}

#Preview {
    YearSummaryView()
        .modelContainer(for: [Exercise.self, WorkoutSession.self], inMemory: true)
}
