//
//  MonthComparisonView.swift
//  Mobilità e Core
//

import SwiftData
import SwiftUI

struct MonthComparisonView: View {
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \WorkoutSession.startedAt, order: .reverse) private var sessions: [WorkoutSession]

    @State private var firstMonth = MonthComparisonView.monthStart(Date())
    @State private var secondMonth: Date

    @State private var shareItem: ShareItem?

    private struct ShareItem: Identifiable {
        let text: String
        var id: Int { text.count }
    }

    init() {
        let current = MonthComparisonView.monthStart(Date())
        let previous = Calendar.current.date(byAdding: .month, value: -1, to: current) ?? current
        _firstMonth = State(initialValue: current)
        _secondMonth = State(initialValue: previous)
    }

    private var calendar: Calendar {
        Calendar.current
    }

    private var months: [Date] {
        var found: [Date] = []

        for session in sessions {
            let start = MonthComparisonView.monthStart(session.startedAt)
            if !found.contains(where: { calendar.isDate($0, inSameDayAs: start) }) {
                found.append(start)
            }
        }

        let current = MonthComparisonView.monthStart(Date())
        if !found.contains(where: { calendar.isDate($0, inSameDayAs: current) }) {
            found.append(current)
        }

        return found.sorted { $0 > $1 }
    }

    private var comparison: MonthComparison {
        MonthComparisonBuilder.make(first: firstMonth, second: secondMonth, sessions: sessions)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    monthPills
                    totalsCard
                    growthCard

                    Text("La condivisione crea un testo con i totali dei due mesi e gli esercizi cresciuti di più.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 28)
            }
            .background(Palette.background)
            .navigationTitle("Confronto mesi")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button { dismiss() } label: {
                        Text("Chiudi")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Palette.accent)
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        shareItem = ShareItem(text: comparison.shareText)
                    } label: {
                        Text("Condividi")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 6)
                            .background(Palette.accent, in: Capsule())
                    }
                    .disabled(sessions.isEmpty)
                }
            }
            .sheet(item: $shareItem) { item in
                ShareSheet(items: [item.text])
            }
        }
    }

    // MARK: - Mesi

    private var monthPills: some View {
        HStack(spacing: 10) {
            monthPill(firstMonth, accent: false) { firstMonth = $0 }
            monthPill(secondMonth, accent: true) { secondMonth = $0 }
        }
    }

    private func monthPill(_ month: Date, accent: Bool, action: @escaping (Date) -> Void) -> some View {
        Menu {
            ForEach(months, id: \.self) { option in
                Button(MonthComparisonView.title(option)) {
                    action(option)
                }
            }
        } label: {
            HStack(spacing: 6) {
                Text(MonthComparisonView.title(month))
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Image(systemName: "chevron.down")
                    .font(.caption2.weight(.bold))
            }
            .foregroundStyle(accent ? Palette.accent : Color.primary)
            .padding(.horizontal, 14)
            .padding(.vertical, 11)
            .frame(maxWidth: .infinity)
            .background(
                accent ? Palette.accent.opacity(0.12) : Palette.inset,
                in: Capsule()
            )
        }
    }

    // MARK: - Totali

    private var totalsCard: some View {
        let first = comparison.first
        let second = comparison.second

        return VStack(spacing: 0) {
            HStack(spacing: 8) {
                Text("")
                    .frame(width: 118, alignment: .leading)

                Spacer(minLength: 4)

                Text(MonthComparisonView.shortTitle(first.monthStart))
                    .font(.caption.weight(.semibold))
                    .monospacedDigit()
                    .frame(width: 54, alignment: .trailing)

                Text(MonthComparisonView.shortTitle(second.monthStart))
                    .font(.caption.weight(.semibold))
                    .monospacedDigit()
                    .frame(width: 54, alignment: .trailing)

                Text("Δ")
                    .font(.caption.weight(.semibold))
                    .frame(width: 58, alignment: .trailing)
            }
            .foregroundStyle(.secondary)
            .padding(.bottom, 10)

            metricRow(title: "Sessioni", first: "\(first.sessions)", second: "\(second.sessions)", deltaValue: Double(second.sessions - first.sessions), deltaText: signed(second.sessions - first.sessions))
            Divider()
            metricRow(title: "Minuti", first: "\(first.minutes)", second: "\(second.minutes)", deltaValue: Double(second.minutes - first.minutes), deltaText: signed(second.minutes - first.minutes))
            Divider()
            metricRow(title: "Serie", first: "\(first.sets)", second: "\(second.sets)", deltaValue: Double(second.sets - first.sets), deltaText: signed(second.sets - first.sets))
            Divider()
            metricRow(title: "Ripetizioni", first: "\(first.reps)", second: "\(second.reps)", deltaValue: Double(second.reps - first.reps), deltaText: signed(second.reps - first.reps))
            Divider()
            metricRow(
                title: "Minuti a sessione",
                first: MonthComparisonNumber.decimal(first.minutesPerSession),
                second: MonthComparisonNumber.decimal(second.minutesPerSession),
                deltaValue: second.minutesPerSession - first.minutesPerSession,
                deltaText: signedDecimal(second.minutesPerSession - first.minutesPerSession)
            )
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private func metricRow(
        title: String,
        first: String,
        second: String,
        deltaValue: Double,
        deltaText: String
    ) -> some View {
        HStack(spacing: 8) {
            Text(title)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .frame(width: 118, alignment: .leading)

            Spacer(minLength: 4)

            Text(first)
                .font(.subheadline.weight(.semibold))
                .monospacedDigit()
                .frame(width: 54, alignment: .trailing)

            Text(second)
                .font(.subheadline.weight(.semibold))
                .monospacedDigit()
                .frame(width: 54, alignment: .trailing)

            HStack(spacing: 3) {
                Image(systemName: deltaValue < 0 ? "arrow.down" : (deltaValue > 0 ? "arrow.up" : "minus"))
                    .font(.system(size: 10, weight: .bold))
                Text(deltaText)
                    .font(.caption.weight(.semibold))
                    .monospacedDigit()
            }
            .foregroundStyle(tint(for: deltaValue))
            .frame(width: 58, alignment: .trailing)
        }
        .padding(.vertical, 11)
    }

    private func tint(for delta: Double) -> Color {
        if delta > 0 { return Palette.green }
        if delta < 0 { return Palette.orange }
        return .secondary
    }

    // MARK: - Crescita

    private var growthCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Esercizi in crescita")
                .font(.headline)

            if comparison.growth.isEmpty {
                Text("Nessun esercizio è cresciuto fra i due mesi scelti.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(comparison.growth.enumerated()), id: \.offset) { index, item in
                        HStack(spacing: 12) {
                            IconBadge(symbol: item.symbol, tint: Palette.accent, size: 38)

                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.name)
                                    .font(.subheadline.weight(.semibold))
                                    .lineLimit(1)
                                Text(item.valuesText)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .monospacedDigit()
                            }

                            Spacer(minLength: 6)

                            Text(item.changeText)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(Palette.green)
                                .monospacedDigit()
                        }
                        .padding(.vertical, 10)

                        if index < comparison.growth.count - 1 {
                            Divider()
                                .padding(.leading, 50)
                        }
                    }
                }
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    // MARK: - Formattazione

    private func signed(_ value: Int) -> String {
        if value > 0 { return "+\(value)" }
        if value < 0 { return "−\(abs(value))" }
        return "0"
    }

    private func signedDecimal(_ value: Double) -> String {
        let rounded = (value * 10).rounded() / 10

        if rounded == 0 { return "0" }

        return "\(rounded > 0 ? "+" : "−")\(MonthComparisonNumber.decimal(abs(rounded)))"
    }

    static func monthStart(_ date: Date) -> Date {
        Calendar.current.dateInterval(of: .month, for: date)?.start ?? date
    }

    static func title(_ date: Date) -> String {
        let calendar = Calendar.current
        let name = date.formatted(.dateTime.month(.wide)).capitalized

        if calendar.component(.year, from: date) == calendar.component(.year, from: Date()) {
            return name
        }

        return "\(name) \(date.formatted(.dateTime.year()))"
    }

    static func shortTitle(_ date: Date) -> String {
        date.formatted(.dateTime.month(.abbreviated))
    }
}
