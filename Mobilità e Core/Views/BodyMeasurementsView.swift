//
//  BodyMeasurementsView.swift
//  Mobilità e Core
//

import Charts
import SwiftData
import SwiftUI

struct BodyMeasurementsView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \BodyMeasurement.monthStart, order: .reverse) private var measurements: [BodyMeasurement]

    @State private var selectedMonth = BodyMeasurementsView.monthStart(Date())
    @State private var editorTarget: EditorTarget?

    private struct EditorTarget: Identifiable {
        let month: Date
        var id: Date { month }
    }

    private var calendar: Calendar {
        Calendar.current
    }

    // MARK: - Dati

    private var months: [Date] {
        var found: [Date] = []

        for measurement in measurements
        where !found.contains(where: { calendar.isDate($0, inSameDayAs: measurement.monthStart) }) {
            found.append(BodyMeasurementsView.monthStart(measurement.monthStart))
        }

        let current = BodyMeasurementsView.monthStart(Date())
        if !found.contains(where: { calendar.isDate($0, inSameDayAs: current) }) {
            found.append(current)
        }

        return found.sorted { $0 > $1 }
    }

    private var selectedMeasurement: BodyMeasurement? {
        measurements.first { calendar.isDate($0.monthStart, inSameDayAs: selectedMonth) }
    }

    private var previousMeasurement: BodyMeasurement? {
        measurements.first { $0.monthStart < selectedMonth }
    }

    private var previousWeight: Double? {
        guard let weight = previousMeasurement?.weightKg, weight > 0 else { return nil }
        return weight
    }

    private var previousMonthText: String {
        guard let previousMeasurement else { return "" }
        return BodyMeasurementsView.monthName(previousMeasurement.monthStart).lowercased()
    }

    /// Le ultime sei rilevazioni con un peso, dalla più vecchia.
    private var chartPoints: [BodyMeasurement] {
        Array(measurements.filter { $0.weightKg > 0 }.prefix(6).reversed())
    }

    private var weightDomain: ClosedRange<Double> {
        let values = chartPoints.map(\.weightKg)
        guard let low = values.min(), let high = values.max(), !values.isEmpty else { return 0...1 }

        let minimum = Swift.max(0, (low - 3).rounded(.down))
        let maximum = Swift.max(minimum + 5, (high + 3).rounded(.up))
        return minimum...maximum
    }

    // MARK: - Vista

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                weightCard
                chartCard
                circumferencesCard
                infoCard
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 28)
        }
        .background(Palette.background)
        .navigationTitle("Misure")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Menu {
                    ForEach(months, id: \.self) { month in
                        Button(BodyMeasurementsView.monthName(month)) {
                            selectedMonth = month
                        }
                    }
                } label: {
                    HStack(spacing: 5) {
                        Text(BodyMeasurementsView.monthName(selectedMonth))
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
                    editorTarget = EditorTarget(month: selectedMonth)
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
        .sheet(item: $editorTarget) { target in
            BodyMeasurementEditor(
                month: target.month,
                measurement: measurement(in: target.month)
            )
        }
    }

    // MARK: - Peso

    private var weightCard: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("PESO")
                .font(.caption.weight(.bold))
                .kerning(1.2)
                .foregroundStyle(.secondary)

            if let measurement = selectedMeasurement, measurement.weightKg > 0 {
                HStack(alignment: .center, spacing: 16) {
                    Text(BodyMeasureText.kilograms(measurement.weightKg))
                        .font(.system(size: 44, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)

                    weightDelta

                    Spacer(minLength: 0)
                }
            } else {
                Text("Nessuna misurazione per questo mese.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .contextMenu {
            Button {
                editorTarget = EditorTarget(month: selectedMonth)
            } label: {
                Label(
                    selectedMeasurement == nil ? "Aggiungi misurazione" : "Modifica misurazione",
                    systemImage: "slider.horizontal.3"
                )
            }

            if let selectedMeasurement {
                Button(role: .destructive) {
                    delete(selectedMeasurement)
                } label: {
                    Label("Elimina misurazione", systemImage: "trash")
                }
            }
        }
    }

    @ViewBuilder
    private var weightDelta: some View {
        if let previousWeight, let current = selectedMeasurement?.weightKg {
            let delta = current - previousWeight

            VStack(alignment: .leading, spacing: 2) {
                if abs(delta) < 0.05 {
                    Text("—")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.secondary)
                } else {
                    HStack(spacing: 4) {
                        Image(systemName: delta < 0 ? "arrow.down" : "arrow.up")
                            .font(.subheadline.weight(.bold))
                        Text(BodyMeasureText.delta(delta, unit: "kg"))
                            .font(.subheadline.weight(.semibold))
                            .monospacedDigit()
                    }
                    .foregroundStyle(delta < 0 ? Palette.green : Palette.orange)
                }

                Text("Rispetto a \(previousMonthText)")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
    }

    // MARK: - Grafico

    private var chartCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Andamento del peso")
                .font(.title3.bold())

            if chartPoints.count < 2 {
                Text("Il grafico compare con almeno due rilevazioni.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            } else {
                Chart(chartPoints) { point in
                    BarMark(
                        x: .value("Mese", BodyMeasureText.shortMonth(point.monthStart)),
                        y: .value("Peso", point.weightKg)
                    )
                    .foregroundStyle(
                        calendar.isDate(point.monthStart, inSameDayAs: selectedMonth)
                            ? Palette.accent
                            : Color.primary.opacity(0.10)
                    )
                    .cornerRadius(6)
                    .annotation(position: .top, spacing: 4) {
                        Text(BodyMeasureText.decimal(point.weightKg))
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(.secondary)
                            .monospacedDigit()
                    }
                }
                .chartYScale(domain: weightDomain)
                .chartYAxis {
                    AxisMarks(position: .leading) { _ in
                        AxisGridLine()
                            .foregroundStyle(Color.primary.opacity(0.06))
                        AxisValueLabel()
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
                .frame(height: 190)
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    // MARK: - Circonferenze

    private var circumferencesCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Circonferenze")
                .font(.title3.bold())

            VStack(spacing: 0) {
                ForEach(Array(BodyMeasureField.allCases.enumerated()), id: \.element) { index, field in
                    circumferenceRow(field)

                    if index < BodyMeasureField.allCases.count - 1 {
                        Divider()
                    }
                }
            }

            Button {
                editorTarget = EditorTarget(month: selectedMonth)
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "plus")
                        .font(.subheadline.weight(.bold))
                    Text("Aggiungi misurazione")
                        .font(.headline)
                }
                .foregroundStyle(Palette.accent)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(Palette.accent.opacity(0.05), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .stroke(Palette.accent.opacity(0.45), style: StrokeStyle(lineWidth: 1, dash: [5, 4]))
                }
            }
            .buttonStyle(.plain)
            .padding(.top, 2)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private func circumferenceRow(_ field: BodyMeasureField) -> some View {
        let value = selectedMeasurement.map { field.value(in: $0) } ?? 0
        let previous = previousMeasurement.map { field.value(in: $0) } ?? 0
        let delta = (value > 0 && previous > 0) ? value - previous : nil

        return HStack(spacing: 12) {
            Text(field.title)
                .font(.body)

            Spacer(minLength: 8)

            Text(value > 0 ? BodyMeasureText.centimeters(value) : "—")
                .font(.title3.weight(.semibold))
                .monospacedDigit()

            deltaLabel(delta)
                .frame(width: 90, alignment: .trailing)
        }
        .padding(.vertical, 13)
    }

    @ViewBuilder
    private func deltaLabel(_ delta: Double?) -> some View {
        if let delta, abs(delta) >= 0.05 {
            HStack(spacing: 4) {
                Image(systemName: delta < 0 ? "arrow.down" : "arrow.up")
                    .font(.caption.weight(.bold))
                Text(BodyMeasureText.delta(delta, unit: "cm"))
                    .font(.subheadline.weight(.semibold))
                    .monospacedDigit()
            }
            .foregroundStyle(delta < 0 ? Palette.green : Palette.orange)
        } else {
            Text("—")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.tertiary)
        }
    }

    // MARK: - Nota

    private var infoCard: some View {
        HStack(alignment: .top, spacing: 14) {
            IconBadge(symbol: "lock", tint: .secondary, size: 40)

            Text("Le misure restano su questo dispositivo e non entrano nel backup.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            Spacer(minLength: 0)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    // MARK: - Azioni

    private func measurement(in month: Date) -> BodyMeasurement? {
        measurements.first { calendar.isDate($0.monthStart, inSameDayAs: month) }
    }

    private func delete(_ measurement: BodyMeasurement) {
        modelContext.delete(measurement)
        try? modelContext.save()
    }

    // MARK: - Formattazione

    static func monthStart(_ date: Date) -> Date {
        Calendar.current.dateInterval(of: .month, for: date)?.start ?? date
    }

    static func monthName(_ date: Date) -> String {
        let calendar = Calendar.current
        let name = date.formatted(.dateTime.month(.wide)).capitalized

        if calendar.component(.year, from: date) == calendar.component(.year, from: Date()) {
            return name
        }

        return "\(name) \(date.formatted(.dateTime.year()))"
    }
}

// MARK: - Editor

struct BodyMeasurementEditor: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    let month: Date
    let measurement: BodyMeasurement?

    @State private var weightText: String
    @State private var waistText: String
    @State private var chestText: String
    @State private var thighText: String
    @State private var confirmDelete = false

    init(month: Date, measurement: BodyMeasurement?) {
        self.month = month
        self.measurement = measurement
        _weightText = State(initialValue: BodyMeasureText.input(measurement?.weightKg))
        _waistText = State(initialValue: BodyMeasureText.input(measurement?.waistCm))
        _chestText = State(initialValue: BodyMeasureText.input(measurement?.chestCm))
        _thighText = State(initialValue: BodyMeasureText.input(measurement?.thighCm))
    }

    private var hasInput: Bool {
        [weightText, waistText, chestText, thighText]
            .contains { BodyMeasureText.value($0) > 0 }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    fieldRow("Peso", unit: "kg", text: $weightText)
                } header: {
                    Text("Peso")
                }

                Section {
                    fieldRow("Vita", unit: "cm", text: $waistText)
                    fieldRow("Torace", unit: "cm", text: $chestText)
                    fieldRow("Coscia", unit: "cm", text: $thighText)
                } header: {
                    Text("Circonferenze")
                } footer: {
                    Text("Lascia vuoto quello che non hai misurato.")
                }

                if measurement != nil {
                    Section {
                        Button(role: .destructive) {
                            confirmDelete = true
                        } label: {
                            Label("Elimina misurazione", systemImage: "trash")
                        }
                    }
                }
            }
            .navigationTitle(BodyMeasurementsView.monthName(month))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Annulla") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Salva") { save() }
                        .fontWeight(.semibold)
                        .disabled(!hasInput)
                }
            }
            .confirmationDialog(
                "Eliminare questa misurazione?",
                isPresented: $confirmDelete,
                titleVisibility: .visible
            ) {
                Button("Elimina", role: .destructive) { delete() }
                Button("Annulla", role: .cancel) { }
            }
        }
    }

    private func fieldRow(_ title: String, unit: String, text: Binding<String>) -> some View {
        HStack(spacing: 10) {
            Text(title)

            Spacer(minLength: 8)

            TextField("—", text: text)
                .keyboardType(.decimalPad)
                .multilineTextAlignment(.trailing)
                .monospacedDigit()
                .frame(maxWidth: 90)

            Text(unit)
                .foregroundStyle(.secondary)
                .font(.subheadline)
        }
    }

    private func save() {
        let monthStart = BodyMeasurementsView.monthStart(month)

        let target: BodyMeasurement
        if let measurement {
            target = measurement
        } else {
            let created = BodyMeasurement(
                monthStart: monthStart,
                weightKg: 0,
                waistCm: 0,
                chestCm: 0,
                thighCm: 0
            )
            modelContext.insert(created)
            target = created
        }

        target.monthStart = monthStart
        target.weightKg = BodyMeasureText.value(weightText)
        target.waistCm = BodyMeasureText.value(waistText)
        target.chestCm = BodyMeasureText.value(chestText)
        target.thighCm = BodyMeasureText.value(thighText)
        target.updatedAt = Date()

        try? modelContext.save()
        dismiss()
    }

    private func delete() {
        guard let measurement else { return }
        modelContext.delete(measurement)
        try? modelContext.save()
        dismiss()
    }
}

// MARK: - Numeri

enum BodyMeasureText {
    /// "72,4" con la virgola italiana; i valori interi senza virgola.
    static func decimal(_ value: Double) -> String {
        let rounded = (Swift.max(0, value) * 10).rounded() / 10

        if rounded == rounded.rounded() {
            return "\(Int(rounded.rounded()))"
        }

        return String(format: "%.1f", rounded).replacingOccurrences(of: ".", with: ",")
    }

    static func kilograms(_ value: Double) -> String {
        "\(decimal(value)) kg"
    }

    static func centimeters(_ value: Double) -> String {
        "\(decimal(value)) cm"
    }

    /// "−0,8 kg", "+0,5 cm".
    static func delta(_ value: Double, unit: String) -> String {
        "\(value < 0 ? "−" : "+")\(decimal(abs(value))) \(unit)"
    }

    /// Valore scritto nel campo di testo: vuoto quando non c'è.
    static func input(_ value: Double?) -> String {
        guard let value, value > 0 else { return "" }
        return decimal(value)
    }

    /// Legge il campo di testo, con la virgola o il punto.
    static func value(_ text: String) -> Double {
        let cleaned = text
            .replacingOccurrences(of: ",", with: ".")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return Swift.max(0, Double(cleaned) ?? 0)
    }

    /// "nov" per l'asse del grafico.
    static func shortMonth(_ date: Date) -> String {
        date.formatted(.dateTime.month(.abbreviated)).lowercased()
    }
}
