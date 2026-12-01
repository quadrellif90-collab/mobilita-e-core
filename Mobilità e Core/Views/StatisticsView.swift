//
//  StatisticsView.swift
//  Mobilità e Core
//

import Charts
import SwiftData
import SwiftUI
import UIKit

struct StatisticsView: View {
    @Query(sort: \WorkoutSession.startedAt, order: .reverse) private var sessions: [WorkoutSession]
    @Query(sort: \Exercise.name) private var exercises: [Exercise]

    @State private var metric: StatisticMetric = .minutes
    @State private var activeSheet: ActiveSheet?

    private enum ActiveSheet: Identifiable {
        case export(URL)
        case year

        var id: String {
            switch self {
            case .export(let url): return "export-\(url.absoluteString)"
            case .year: return "year"
            }
        }
    }

    private var weeks: [PeriodPoint] {
        TrainingStatistics.weeklyPoints(sessions: sessions)
    }

    private var months: [PeriodPoint] {
        TrainingStatistics.monthlyPoints(sessions: sessions)
    }

    private var districtStats: [DistrictStat] {
        TrainingStatistics.districtStats(sessions: sessions, exercises: exercises)
    }

    private var goalStats: [GoalStat] {
        TrainingStatistics.goalStats(sessions: sessions)
    }

    private var comparison: (current: Int, previous: Int) {
        TrainingStatistics.comparison(sessions: sessions, metric: metric)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                if sessions.isEmpty {
                    EmptyStateView(
                        title: "Nessun dato",
                        message: "Completa qualche allenamento: qui trovi settimane, mesi, distretti e obiettivi.",
                        symbol: "chart.bar"
                    )
                } else {
                    metricPicker
                    comparisonCard
                    yearCard
                    chartCard(title: "Ultime 8 settimane", points: weeks)
                    chartCard(title: "Ultimi 6 mesi", points: months)
                    districtsCard
                    goalsCard
                    exportCard
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 28)
        }
        .background(Palette.background)
        .navigationTitle("Statistiche")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $activeSheet) { sheet in
            switch sheet {
            case .export(let url):
                ShareSheet(items: [url])
            case .year:
                YearSummaryView()
            }
        }
    }

    // MARK: - Selettore

    private var metricPicker: some View {
        Picker("Metrica", selection: $metric) {
            ForEach(StatisticMetric.allCases) { item in
                Text(item.title).tag(item)
            }
        }
        .pickerStyle(.segmented)
    }

    // MARK: - Confronto tra settimane

    private var comparisonCard: some View {
        let current = comparison.current
        let previous = comparison.previous
        let delta = previous > 0 ? (Double(current - previous) / Double(previous)) * 100 : nil

        return VStack(alignment: .leading, spacing: 12) {
            Text("Questa settimana")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.secondary)

            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text("\(current)")
                    .font(.system(size: 40, weight: .bold, design: .rounded))
                    .foregroundStyle(Palette.accent)
                    .monospacedDigit()

                Text(metric.shortTitle)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                Spacer()

                if let delta {
                    Label(
                        String(format: "%+.0f%%", delta),
                        systemImage: delta >= 0 ? "arrow.up.right" : "arrow.down.right"
                    )
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(delta >= 0 ? Palette.green : Palette.orange)
                }
            }

            Text("Settimana precedente: \(previous) \(metric.shortTitle)")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    // MARK: - Riepilogo dell'anno

    private var yearCard: some View {
        Button {
            activeSheet = .year
        } label: {
            HStack(spacing: 14) {
                IconBadge(symbol: "calendar", tint: Palette.accent, size: 44)

                VStack(alignment: .leading, spacing: 2) {
                    Text("Il tuo anno")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                    Text("Sessioni, distretto e record dell'anno")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.leading)
                }

                Spacer(minLength: 6)

                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
            .padding(16)
            .background(Palette.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    // MARK: - Grafici

    private func chartCard(title: String, points: [PeriodPoint]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(title)
                    .font(.headline)
                Spacer()
                Text(metric.title.lowercased())
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            if points.allSatisfy({ metric.value($0) == 0 }) {
                Text("Nessun dato nel periodo.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            } else {
                Chart(points) { point in
                    BarMark(
                        x: .value("Periodo", point.label),
                        y: .value(metric.title, metric.value(point))
                    )
                    .foregroundStyle(Palette.accent)
                    .cornerRadius(5)
                }
                .frame(height: 170)
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    // MARK: - Ripartizioni

    private var districtsCard: some View {
        let total = districtStats.reduce(0) { $0 + $1.seconds }

        return VStack(alignment: .leading, spacing: 12) {
            Text("Tempo per distretto")
                .font(.headline)

            if districtStats.isEmpty {
                Text("Il tempo per distretto compare dopo le prime serie completate.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            } else {
                VStack(spacing: 12) {
                    ForEach(districtStats.prefix(8)) { stat in
                        barRow(
                            title: stat.district.title,
                            valueText: stat.seconds.clockString,
                            fraction: total > 0 ? Double(stat.seconds) / Double(total) : 0,
                            tint: Palette.accent
                        )
                    }
                }
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private var goalsCard: some View {
        let total = goalStats.reduce(0) { $0 + $1.minutes }

        return VStack(alignment: .leading, spacing: 12) {
            Text("Ripartizione per obiettivo")
                .font(.headline)

            if goalStats.isEmpty {
                Text("Nessuna sessione registrata.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            } else {
                VStack(spacing: 12) {
                    ForEach(goalStats) { stat in
                        barRow(
                            title: stat.goal.title,
                            valueText: "\(stat.minutes) min · \(stat.sessions) sessioni",
                            fraction: total > 0 ? Double(stat.minutes) / Double(total) : 0,
                            tint: stat.goal.tint
                        )
                    }
                }
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private func barRow(title: String, valueText: String, fraction: Double, tint: Color) -> some View {
        VStack(spacing: 6) {
            HStack {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                Spacer()
                Text(valueText)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }

            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.primary.opacity(0.08))
                    Capsule()
                        .fill(tint)
                        .frame(width: max(6, proxy.size.width * min(1, max(0, fraction))))
                }
            }
            .frame(height: 8)
        }
    }

    // MARK: - Esportazione

    private var exportCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Esporta i dati")
                .font(.headline)

            Text("Un file di testo con tutte le sessioni: scheda, serie, ripetizioni e secondi per esercizio.")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            Button {
                export()
            } label: {
                Label("Esporta sessioni", systemImage: "square.and.arrow.up")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 4)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .buttonBorderShape(.capsule)
            .tint(Palette.accent)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private func export() {
        let text = TrainingStatistics.exportText(sessions: sessions)
        guard let data = text.data(using: .utf8) else { return }

        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        let name = "MobilitaECore-Sessioni-\(formatter.string(from: Date())).txt"
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(name)

        do {
            try data.write(to: url, options: .atomic)
            activeSheet = .export(url)
        } catch {
            return
        }
    }
}

/// Condivisione del file esportato.
struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) { }
}
