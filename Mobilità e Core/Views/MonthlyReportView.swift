//
//  MonthlyReportView.swift
//  Mobilità e Core
//

import SwiftData
import SwiftUI

struct MonthlyReportView: View {
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \WorkoutSession.startedAt, order: .reverse) private var sessions: [WorkoutSession]
    @Query(sort: \Exercise.name) private var exercises: [Exercise]

    @State private var month = MonthlyReportView.monthStart(Date())
    @State private var shareFile: ShareFile?

    private struct ShareFile: Identifiable {
        let url: URL
        var id: String { url.absoluteString }
    }

    private var calendar: Calendar {
        Calendar.current
    }

    // MARK: - Dati

    private var report: MonthlyReport {
        MonthlyReport.make(month: month, sessions: sessions, exercises: exercises)
    }

    private var months: [Date] {
        var found: [Date] = []

        for session in sessions {
            let start = MonthlyReportView.monthStart(session.startedAt)
            if !found.contains(where: { calendar.isDate($0, inSameDayAs: start) }) {
                found.append(start)
            }
        }

        let current = MonthlyReportView.monthStart(Date())
        if !found.contains(where: { calendar.isDate($0, inSameDayAs: current) }) {
            found.append(current)
        }

        return found.sorted { $0 > $1 }
    }

    private var monthTitle: String {
        MonthlyReportView.title(month)
    }

    // MARK: - Vista

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    summaryCard
                    comparisonCard
                    districtCard
                    sessionsCard

                    Text("Il PDF contiene grafici e tabelle del mese.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 28)
            }
            .background(Palette.background)
            .navigationTitle("Report")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Menu {
                        ForEach(months, id: \.self) { option in
                            Button(MonthlyReportView.title(option)) {
                                month = option
                            }
                        }
                    } label: {
                        HStack(spacing: 5) {
                            Text(monthTitle)
                                .font(.subheadline.weight(.semibold))
                            Image(systemName: "chevron.down")
                                .font(.caption2.weight(.bold))
                        }
                        .foregroundStyle(Palette.accent)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 6)
                        .background(Palette.accent.opacity(0.12), in: Capsule())
                    }
                }

                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        share()
                    } label: {
                        Text("Condividi")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 6)
                            .background(Palette.accent, in: Capsule())
                    }
                    .disabled(report.sessions.isEmpty)
                }
            }
            .sheet(item: $shareFile) { file in
                ShareSheet(items: [file.url])
            }
        }
    }

    // MARK: - Riepilogo

    private var summaryCard: some View {
        HStack(alignment: .top, spacing: 14) {
            VStack(alignment: .leading, spacing: 2) {
                Text(MonthlyReport.monthTitle(month).uppercased())
                    .font(.caption.weight(.semibold))
                    .kerning(0.8)
                    .foregroundStyle(.secondary)

                Text("\(report.sessions.count)")
                    .font(.system(size: 46, weight: .bold, design: .rounded))
                    .foregroundStyle(Palette.accent)
                    .monospacedDigit()

                Text("sessioni")
                    .font(.title3.bold())

                Text("\(report.minutes) minuti · \(report.sets) serie")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            barsBadge
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private var barsBadge: some View {
        HStack(alignment: .bottom, spacing: 5) {
            ForEach(Array(report.weeklyMinutes.enumerated()), id: \.offset) { index, value in
                Capsule()
                    .fill(Palette.accent.opacity(index == report.weeklyMinutes.count - 1 ? 1 : 0.3))
                    .frame(width: 9, height: barHeight(value, isLast: index == report.weeklyMinutes.count - 1))
            }
        }
        .frame(width: 84, height: 92)
        .background(Palette.accent.opacity(0.08), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private func barHeight(_ value: Int, isLast: Bool) -> CGFloat {
        let maximum = max(1, report.weeklyMinutes.max() ?? 1)
        let base = 18 + CGFloat(value) / CGFloat(maximum) * 52
        return isLast ? max(28, base) : max(12, base)
    }

    // MARK: - Confronto

    private var comparisonCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Confronto")
                .font(.title3.bold())

            HStack(spacing: 10) {
                comparisonTile(
                    value: signed(report.comparison.sessions),
                    label: "sessioni",
                    delta: Double(report.comparison.sessions)
                )
                comparisonTile(
                    value: signed(report.comparison.minutes),
                    label: "minuti",
                    delta: Double(report.comparison.minutes)
                )
                comparisonTile(
                    value: signedDecimal(report.comparison.minutesPerSession),
                    label: "minuti a sessione",
                    delta: report.comparison.minutesPerSession
                )
            }

            Text("Rispetto a \(previousMonthTitle)")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private func comparisonTile(value: String, label: String, delta: Double) -> some View {
        VStack(spacing: 6) {
            HStack(spacing: 4) {
                Image(systemName: delta < 0 ? "arrowtriangle.down.fill" : "arrowtriangle.up.fill")
                    .font(.system(size: 11, weight: .bold))
                Text(value)
                    .font(.headline)
                    .monospacedDigit()
            }
            .foregroundStyle(tint(for: delta))

            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .padding(.horizontal, 6)
        .background(Palette.accent.opacity(0.08), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private func tint(for delta: Double) -> Color {
        if delta > 0 { return Palette.green }
        if delta < 0 { return Palette.red }
        return .secondary
    }

    private var previousMonthTitle: String {
        let previous = calendar.date(byAdding: .month, value: -1, to: month) ?? month
        return previous.formatted(.dateTime.month(.wide))
    }

    // MARK: - Distretto

    private var districtCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Distretto più allenato")
                .font(.title3.bold())

            if let district = report.topDistrict {
                HStack(alignment: .center, spacing: 14) {
                    ZStack {
                        Circle()
                            .fill(Palette.green.opacity(0.12))
                        Image(systemName: district.symbol)
                            .font(.system(size: 28, weight: .regular))
                            .foregroundStyle(Palette.green)
                    }
                    .frame(width: 64, height: 64)

                    VStack(alignment: .leading, spacing: 6) {
                        HStack(alignment: .firstTextBaseline) {
                            Text(district.title)
                                .font(.title3.bold())
                            Spacer(minLength: 8)
                            Text("\(Int((report.districtShare * 100).rounded()))% del tempo")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .monospacedDigit()
                        }

                        GeometryReader { proxy in
                            ZStack(alignment: .leading) {
                                Capsule()
                                    .fill(Color.primary.opacity(0.08))
                                Capsule()
                                    .fill(Palette.accent)
                                    .frame(width: max(8, proxy.size.width * min(1, report.districtShare)))
                            }
                        }
                        .frame(height: 10)
                    }
                }
            } else {
                Text("Nessun distretto registrato nel mese.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    // MARK: - Sessioni

    private var sessionsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Le sessioni")
                .font(.title3.bold())

            if report.sessions.isEmpty {
                Text("Nessuna sessione nel mese scelto.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(report.sessions.prefix(5).enumerated()), id: \.offset) { index, session in
                        NavigationLink {
                            SessionDetailView(session: session)
                        } label: {
                            sessionRow(session)
                        }
                        .buttonStyle(.plain)

                        if index < min(5, report.sessions.count) - 1 {
                            Divider()
                                .padding(.leading, 16)
                        }
                    }
                }

                NavigationLink {
                    SessionCalendarView()
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "plus")
                            .font(.subheadline.weight(.bold))
                        Text("Vedi tutte le sessioni")
                            .font(.subheadline.weight(.semibold))
                        Spacer(minLength: 6)
                        Image(systemName: "chevron.right")
                            .font(.caption.weight(.semibold))
                    }
                    .foregroundStyle(Palette.accent)
                    .padding(.vertical, 4)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private func sessionRow(_ session: WorkoutSession) -> some View {
        HStack(spacing: 10) {
            Text(MonthlyReport.dayText(session.startedAt))
                .font(.caption)
                .foregroundStyle(.secondary)
                .frame(width: 48, alignment: .leading)

            Text(session.workoutTitle)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.primary)
                .lineLimit(1)

            Spacer(minLength: 8)

            Text("\(session.durationSeconds / 60) min · \(session.completedSets) serie")
                .font(.caption)
                .foregroundStyle(.secondary)
                .monospacedDigit()

            Image(systemName: "chevron.right")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.tertiary)
        }
        .padding(.vertical, 11)
        .contentShape(Rectangle())
    }

    // MARK: - Azioni

    private func share() {
        guard let url = MonthlyReportPDF.makeFile(report: report) else { return }
        shareFile = ShareFile(url: url)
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
        return "\(rounded > 0 ? "+" : "−")\(decimal(abs(rounded)))"
    }

    private func decimal(_ value: Double) -> String {
        let rounded = (value * 10).rounded() / 10

        if rounded == rounded.rounded() {
            return "\(Int(rounded.rounded()))"
        }

        return String(format: "%.1f", rounded).replacingOccurrences(of: ".", with: ",")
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
}
