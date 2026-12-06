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
        case report
        case months

        var id: String {
            switch self {
            case .export(let url): return "export-\(url.absoluteString)"
            case .year: return "year"
            case .report: return "report"
            case .months: return "months"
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

    private var equipmentSummary: EquipmentSummary {
        EquipmentStats.summary(from: sessions)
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
                    consistencyCard
                    recapCard
                    bodyMapCard
                    reportCard
                    monthsComparisonCard
                    yearCard
                    chartCard(title: "Ultime 8 settimane", points: weeks)
                    chartCard(title: "Ultimi 6 mesi", points: months)
                    districtsCard
                    goalsCard
                    equipmentCard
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
            case .report:
                MonthlyReportView()
            case .months:
                MonthComparisonView()
            }
        }
    }

    // MARK: - Costanza

    private var consistencyCard: some View {
        NavigationLink {
            ConsistencyView()
        } label: {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 12) {
                    IconBadge(symbol: "flame.fill", tint: Palette.teal, size: 42)

                    VStack(alignment: .leading, spacing: 2) {
                        Text("La costanza")
                            .font(.title3.bold())
                        Text(consistencySubtitle)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    Spacer(minLength: 0)

                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.tertiary)
                }

                Text("I dodici mesi in quadratini, come su GitHub: un quadratino per giorno e quanto ti sei mosso. Si condivide come immagine.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private var consistencySubtitle: String {
        let current = Consistency.streak(sessions: sessions)
        guard current > 0 else { return "Nessun giorno di fila: basta un allenamento" }
        return "\(current) giorni di fila · record \(Consistency.bestStreak(sessions: sessions))"
    }

    // MARK: - La settimana

    private var recapCard: some View {
        NavigationLink {
            WeekRecapView()
        } label: {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 12) {
                    IconBadge(symbol: "calendar.badge.clock", tint: Palette.indigo, size: 42)

                    VStack(alignment: .leading, spacing: 2) {
                        Text("La settimana")
                            .font(.title3.bold())
                        Text(recapSubtitle)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    Spacer(minLength: 0)

                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.tertiary)
                }
            }
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private var recapSubtitle: String {
        let recap = WeekRecapPlanner.recap(
            sessions: sessions,
            exercises: exercises,
            sessionGoal: UserDefaults.standard.object(forKey: "weeklySessionGoal") as? Int ?? 4,
            minuteGoal: UserDefaults.standard.object(forKey: "weeklyMinuteGoal") as? Int ?? 240
        )

        guard !recap.sessions.isEmpty else {
            return "Nessuna seduta questa settimana"
        }

        return "\(recap.sessions.count) sedute · \(recap.minutes) min · \(recap.verdict.lowercased())"
    }

    // MARK: - Mappa del corpo

    private var bodyMapCard: some View {
        NavigationLink {
            BodyMapView(mode: .training)
        } label: {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 12) {
                    IconBadge(symbol: "figure.stand", tint: Palette.teal, size: 42)

                    VStack(alignment: .leading, spacing: 2) {
                        Text("La mappa del corpo")
                            .font(.title3.bold())
                        Text("Dove hai lavorato negli ultimi 28 giorni")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    Spacer(minLength: 0)

                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.tertiary)
                }

                Text("Una zona per ogni distretto: più è piena, più tempo hai lavorato lì. Tocca una zona per vedere i minuti e gli esercizi della libreria.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        }
        .buttonStyle(.plain)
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

    // MARK: - Confronto tra mesi

    private var monthsComparisonCard: some View {
        Button {
            activeSheet = .months
        } label: {
            HStack(spacing: 14) {
                IconBadge(symbol: "calendar.badge.clock", tint: Palette.indigo, size: 44)

                VStack(alignment: .leading, spacing: 2) {
                    Text("Confronta due mesi")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                    Text("Totali affiancati e esercizi in crescita")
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

    // MARK: - Report del mese

    private var reportCard: some View {
        Button {
            activeSheet = .report
        } label: {
            HStack(spacing: 14) {
                IconBadge(symbol: "chart.bar.doc.horizontal", tint: Palette.accent, size: 44)

                VStack(alignment: .leading, spacing: 2) {
                    Text("Report del mese")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                    Text("Riepilogo, confronto e PDF del mese")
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

    // MARK: - Attrezzo

    private var equipmentCard: some View {
        let summary = equipmentSummary
        let total = summary.stats.reduce(0) { $0 + $1.seconds }

        return VStack(alignment: .leading, spacing: 12) {
            Text("Attrezzo")
                .font(.headline)

            if summary.stats.isEmpty {
                Text("Il tempo per attrezzo compare dopo le prime serie completate.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                VStack(spacing: 12) {
                    ForEach(summary.stats) { stat in
                        barRow(
                            title: stat.equipment.title,
                            valueText: stat.seconds.clockString,
                            fraction: total > 0 ? Double(stat.seconds) / Double(total) : 0,
                            tint: Palette.accent
                        )
                    }
                }

                if let weight = summary.bestWeightKg {
                    Divider()

                    HStack(spacing: 8) {
                        Image(systemName: Equipment.manubri.symbol)
                            .font(.footnote)
                            .foregroundStyle(Palette.accent)

                        Text("Meglio con i manubri: \(BlockPlan.formattedWeight(weight)) kg")
                            .font(.subheadline.weight(.semibold))
                            .monospacedDigit()

                        Spacer(minLength: 6)

                        if let date = summary.bestWeightDate {
                            Text(date.formatted(.dateTime.day().month(.abbreviated)))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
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

            Text("Un file di testo con tutte le sessioni — scheda, serie, ripetizioni e secondi per esercizio — oppure un CSV, una riga per esercizio, da aprire in un foglio di calcolo.")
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

            Button {
                exportCSV()
            } label: {
                Label("Esporta CSV", systemImage: "tablecells")
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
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

    /// Le stesse sessioni in CSV, pronte per un foglio di calcolo.
    private func exportCSV() {
        let csv = TrainingStatistics.exportCSV(sessions: sessions)
        guard let data = csv.data(using: .utf8) else { return }

        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        let name = "MobilitaECore-Sessioni-\(formatter.string(from: Date())).csv"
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
