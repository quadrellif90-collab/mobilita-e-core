//
//  PainDiaryView.swift
//  Mobilità e Core
//

import Charts
import SwiftData
import SwiftUI

struct PainDiaryView: View {
    @Query(sort: \WorkoutSession.startedAt, order: .reverse) private var sessions: [WorkoutSession]

    @State private var showEditor = false

    private struct DistrictRow: Identifiable {
        let district: MuscleDistrict
        let level: Double
        var id: String { district.rawValue }
    }

    private struct WeekPoint: Identifiable {
        let start: Date
        let average: Double
        var id: Date { start }
    }

    private struct WeekEntry {
        let session: WorkoutSession
        let entries: [PainEntry]
    }

    private var calendar: Calendar {
        var calendar = Calendar.current
        calendar.firstWeekday = 2
        return calendar
    }

    // MARK: - Dati

    private var weekEntries: [WeekEntry] {
        guard let interval = weekInterval(offset: 0) else { return [] }

        return sessions
            .filter { interval.contains($0.startedAt) }
            .compactMap { session in
                let entries = session.painEntries.filter { $0.level > 0 }
                return entries.isEmpty ? nil : WeekEntry(session: session, entries: entries)
            }
    }

    private var districtRows: [DistrictRow] {
        var totals: [MuscleDistrict: (sum: Int, count: Int)] = [:]

        for entry in weekEntries {
            for pain in entry.entries {
                let current = totals[pain.district] ?? (0, 0)
                totals[pain.district] = (current.sum + pain.level, current.count + 1)
            }
        }

        return totals
            .map { DistrictRow(district: $0.key, level: Double($0.value.sum) / Double(max(1, $0.value.count))) }
            .sorted { $0.level < $1.level }
    }

    private var weekPoints: [WeekPoint] {
        [-3, -2, -1, 0].compactMap { offset in
            guard let interval = weekInterval(offset: offset) else { return nil }

            let levels = sessions
                .filter { interval.contains($0.startedAt) }
                .flatMap { $0.painEntries }
                .map(\.level)
                .filter { $0 > 0 }

            let average = levels.isEmpty ? 0 : Double(levels.reduce(0, +)) / Double(levels.count)
            return WeekPoint(start: interval.start, average: average)
        }
    }

    private var fourWeekEntries: [PainEntry] {
        guard
            let start = weekInterval(offset: -3)?.start,
            let end = weekInterval(offset: 0)?.end
        else { return [] }

        return sessions
            .filter { $0.startedAt >= start && $0.startedAt < end }
            .flatMap { $0.painEntries.filter { $0.level > 0 } }
    }

    private var painSessionCount: Int {
        guard
            let start = weekInterval(offset: -3)?.start,
            let end = weekInterval(offset: 0)?.end
        else { return 0 }

        return sessions.filter { session in
            session.startedAt >= start && session.startedAt < end && session.hasPain
        }.count
    }

    private var overallAverage: Double {
        let entries = fourWeekEntries
        guard !entries.isEmpty else { return 0 }
        return Double(entries.reduce(0) { $0 + $1.level }) / Double(entries.count)
    }

    private var summaryLine: String {
        let sessionText = painSessionCount == 1 ? "1 sessione" : "\(painSessionCount) sessioni"
        return "Media \(PainScale.text(overallAverage)) su 10 · \(sessionText) con dolore"
    }

    // MARK: - Vista

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                districtsCard
                mapRow
                weeksCard
                noteCard
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 28)
        }
        .background(Palette.background)
        .navigationTitle("Diario")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Text("Questa settimana")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Palette.accent)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 6)
                    .background(Palette.accent.opacity(0.12), in: Capsule())
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showEditor = true
                } label: {
                    Text("Aggiungi")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 6)
                        .background(Palette.accent, in: Capsule())
                }
            }
        }
        .sheet(isPresented: $showEditor) {
            PainLogSheet(sessions: sessions)
        }
    }

    /// La mappa del corpo, per segnare dove fa male.
    private var mapRow: some View {
        NavigationLink {
            BodyMapView(mode: .pain)
        } label: {
            HStack(spacing: 12) {
                IconBadge(symbol: "figure.stand", tint: Palette.rose, size: 42)

                VStack(alignment: .leading, spacing: 2) {
                    Text("Mappa del dolore")
                        .font(.headline)
                    Text("Tocca la zona che ti dà fastidio")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer(minLength: 0)

                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Palette.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private var districtsCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Fastidio per distretto")
                .font(.title3.bold())

            if districtRows.isEmpty {
                Text("Nessun fastidio registrato questa settimana.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                VStack(spacing: 14) {
                    ForEach(districtRows) { row in
                        rowView(row)
                    }
                }
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private func rowView(_ row: DistrictRow) -> some View {
        HStack(spacing: 12) {
            Text(row.district.title)
                .font(.headline)
                .frame(width: 104, alignment: .leading)
                .lineLimit(1)
                .minimumScaleFactor(0.8)

            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.primary.opacity(0.08))
                    Capsule()
                        .fill(PainScale.tint(for: Int(row.level.rounded())))
                        .frame(width: max(8, proxy.size.width * min(1, row.level / 10)))
                }
            }
            .frame(height: 10)

            Text("\(Int(row.level.rounded()))")
                .font(.title3.weight(.semibold))
                .foregroundStyle(.secondary)
                .monospacedDigit()
                .frame(width: 26, alignment: .trailing)
        }
    }

    private var weeksCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Ultime 4 settimane")
                .font(.title3.bold())

            if fourWeekEntries.isEmpty {
                Text("Nessun fastidio nelle ultime 4 settimane.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                Chart(weekPoints) { point in
                    BarMark(
                        x: .value("Settimana", weekLabel(point.start)),
                        y: .value("Fastidio", point.average)
                    )
                    .foregroundStyle(Palette.accent)
                    .cornerRadius(6)
                }
                .chartYScale(domain: 0...10)
                .chartYAxis {
                    AxisMarks(position: .leading, values: [0, 2, 4, 6, 8, 10]) { _ in
                        AxisGridLine(stroke: StrokeStyle(lineWidth: 1, dash: [4]))
                            .foregroundStyle(Color.primary.opacity(0.10))
                        AxisValueLabel()
                    }
                }
                .chartXAxis {
                    AxisMarks { _ in
                        AxisValueLabel()
                    }
                }
                .frame(height: 190)

                Text(summaryLine)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private var noteCard: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "info.circle")
                .font(.title3)
                .foregroundStyle(.secondary)
                .frame(width: 26)

            Text("Il diario del dolore serve a notare schemi, non sostituisce un parere medico.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            Spacer(minLength: 0)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    // MARK: - Settimane

    private func weekInterval(offset: Int) -> DateInterval? {
        guard
            let currentStart = calendar.dateInterval(of: .weekOfYear, for: Date())?.start,
            let start = calendar.date(byAdding: .weekOfYear, value: offset, to: currentStart)
        else { return nil }

        return calendar.dateInterval(of: .weekOfYear, for: start)
    }

    private func weekLabel(_ date: Date) -> String {
        date.formatted(.dateTime.day().month(.abbreviated))
    }
}

/// Righe distretto + fastidio, condivise dal riepilogo del player e dal diario.
struct PainEntryEditor: View {
    @Binding var entries: [PainEntry]

    private var availableDistricts: [MuscleDistrict] {
        MuscleDistrict.allCases.filter { district in
            !entries.contains { $0.district == district }
        }
    }

    var body: some View {
        VStack(spacing: 12) {
            ForEach(entries) { entry in
                row(entry)
            }

            Menu {
                ForEach(availableDistricts) { district in
                    Button(district.title) {
                        entries.append(PainEntry(district: district, level: 5))
                    }
                }
            } label: {
                Label("Aggiungi distretto", systemImage: "plus")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Palette.accent)
            }
            .disabled(availableDistricts.isEmpty)
        }
    }

    private func row(_ entry: PainEntry) -> some View {
        HStack(spacing: 10) {
            Text(entry.district.title)
                .font(.subheadline.weight(.semibold))
                .frame(width: 92, alignment: .leading)
                .lineLimit(1)
                .minimumScaleFactor(0.8)

            Slider(value: binding(for: entry), in: 0...10, step: 1)
                .tint(PainScale.tint(for: entry.level))

            Text("\(entry.level)")
                .font(.title3.bold())
                .foregroundStyle(.secondary)
                .monospacedDigit()
                .frame(width: 26, alignment: .trailing)

            Button {
                entries.removeAll { $0.id == entry.id }
            } label: {
                Image(systemName: "xmark")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Rimuovi \(entry.district.title)")
        }
    }

    private func binding(for entry: PainEntry) -> Binding<Double> {
        Binding(
            get: { Double(entry.level) },
            set: { newValue in
                guard let index = entries.firstIndex(where: { $0.id == entry.id }) else { return }
                entries[index].level = min(10, max(0, Int(newValue.rounded())))
            }
        )
    }
}

/// Aggiunge o corregge il fastidio di una sessione già salvata.
struct PainLogSheet: View {
    let sessions: [WorkoutSession]

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    @State private var selectedID: UUID?
    @State private var entries: [PainEntry] = []
    @State private var didLoad = false

    private var selected: WorkoutSession? {
        sessions.first { $0.uid == selectedID }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Sessione") {
                    Menu {
                        ForEach(sessions) { session in
                            Button(menuLabel(session)) {
                                selectedID = session.uid
                                entries = session.painEntries
                            }
                        }
                    } label: {
                        HStack {
                            Text(selected.map { dateLabel($0.startedAt) } ?? "Scegli la sessione")
                                .foregroundStyle(.primary)
                            Spacer()
                            Image(systemName: "chevron.down")
                                .font(.caption2.weight(.bold))
                                .foregroundStyle(Palette.accent)
                        }
                    }
                }

                if selected != nil {
                    Section("Fastidio per distretto") {
                        PainEntryEditor(entries: $entries)
                        Text("Da 0 a 10. A zero il distretto non entra nel diario.")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .navigationTitle("Aggiungi fastidio")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Annulla") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Salva") { save() }
                        .fontWeight(.semibold)
                        .disabled(selected == nil)
                }
            }
            .task {
                guard !didLoad else { return }
                didLoad = true
                if let first = sessions.first {
                    selectedID = first.uid
                    entries = first.painEntries
                }
            }
        }
    }

    private func save() {
        if let session = selected {
            session.painEntries = entries.filter { $0.level > 0 }
            try? modelContext.save()
        }
        dismiss()
    }

    private func menuLabel(_ session: WorkoutSession) -> String {
        "\(session.workoutTitle) · \(dateLabel(session.startedAt))"
    }

    private func dateLabel(_ date: Date) -> String {
        date.formatted(.dateTime.weekday(.wide).day().month(.abbreviated))
    }
}
