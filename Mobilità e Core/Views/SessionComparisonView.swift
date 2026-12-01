//
//  SessionComparisonView.swift
//  Mobilità e Core
//

import SwiftData
import SwiftUI

struct SessionComparisonView: View {
    @Environment(\.dismiss) private var dismiss

    @Query(sort: \WorkoutSession.startedAt, order: .reverse) private var sessions: [WorkoutSession]
    @Query(sort: \Exercise.name) private var exercises: [Exercise]

    @State private var leftID: UUID?
    @State private var rightID: UUID?
    @State private var didLoad = false

    private struct ComparisonRow: Identifiable {
        let exerciseID: String
        let name: String
        let symbol: String
        let category: ExerciseCategory?
        let left: ExerciseLog
        let right: ExerciseLog
        var id: String { exerciseID }
    }

    private struct SingleRow: Identifiable {
        let exerciseID: String
        let name: String
        let symbol: String
        let category: ExerciseCategory?
        let date: Date
        var id: String { "\(exerciseID)-\(date.timeIntervalSince1970)" }
    }

    private struct Delta {
        let text: String
        let tint: Color
        let symbol: String?
    }

    private var left: WorkoutSession? { resolve(leftID) }
    private var right: WorkoutSession? { resolve(rightID) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                if sessions.count < 2 {
                    EmptyStateView(
                        title: "Servono due sessioni",
                        message: "Completa almeno due allenamenti: qui puoi confrontarli esercizio per esercizio.",
                        symbol: "arrow.left.arrow.right"
                    )
                    .padding(.top, 12)
                } else if let left, let right {
                    pickers(left: left, right: right)
                    summaryCard(left: left, right: right)
                    exercisesSection(left: left, right: right)
                    singlesSection(left: left, right: right)
                } else {
                    ProgressView()
                        .frame(maxWidth: .infinity)
                        .padding(.top, 70)
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 28)
        }
        .background(Palette.background)
        .navigationTitle("Confronto")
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
        }
        .task { loadDefaults() }
    }

    // MARK: - Scelta delle sessioni

    private func pickers(left: WorkoutSession, right: WorkoutSession) -> some View {
        HStack(spacing: 10) {
            Menu {
                ForEach(sessions.filter { $0.uid != right.uid }) { session in
                    Button(menuLabel(session)) { leftID = session.uid }
                }
            } label: {
                pill(dateLabel(left.startedAt), accent: false)
            }

            Menu {
                ForEach(sessions.filter { $0.uid != left.uid }) { session in
                    Button(menuLabel(session)) { rightID = session.uid }
                }
            } label: {
                pill(dateLabel(right.startedAt), accent: true)
            }
        }
    }

    private func pill(_ text: String, accent: Bool) -> some View {
        HStack(spacing: 6) {
            Text(text)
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
        .background(accent ? Palette.accent.opacity(0.12) : Palette.inset, in: Capsule())
    }

    // MARK: - Totali

    private func summaryCard(left: WorkoutSession, right: WorkoutSession) -> some View {
        HStack(spacing: 0) {
            summaryColumn(
                value: minutes(right),
                label: "minuti",
                delta: percent(from: minutes(left), to: minutes(right))
            )

            Divider()
                .frame(height: 100)

            summaryColumn(
                value: right.completedSets,
                label: "serie",
                delta: percent(from: left.completedSets, to: right.completedSets)
            )

            Divider()
                .frame(height: 100)

            summaryColumn(
                value: right.completedReps,
                label: "rip",
                delta: percent(from: left.completedReps, to: right.completedReps)
            )
        }
        .padding(.vertical, 18)
        .padding(.horizontal, 8)
        .frame(maxWidth: .infinity)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private func summaryColumn(value: Int, label: String, delta: Int?) -> some View {
        VStack(spacing: 6) {
            Text("\(value)")
                .font(.system(size: 32, weight: .bold, design: .rounded))
                .foregroundStyle(Palette.accent)
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.7)

            Text(label)
                .font(.subheadline)
                .foregroundStyle(.secondary)

            deltaChip(delta)
        }
        .frame(maxWidth: .infinity)
    }

    private func deltaChip(_ value: Int?) -> some View {
        let positive = (value ?? 0) > 0
        let negative = (value ?? 0) < 0
        let tint: Color = positive ? Palette.green : (negative ? Palette.red : Color.secondary)

        let text: String
        if let value {
            text = value == 0 ? "0%" : String(format: "%+d%%", value)
        } else {
            text = "—"
        }

        return HStack(spacing: 4) {
            if let value, value != 0 {
                Image(systemName: value > 0 ? "arrow.up" : "arrow.down")
                    .font(.caption2.weight(.bold))
            }
            Text(text)
                .font(.caption.weight(.semibold))
                .monospacedDigit()
        }
        .foregroundStyle(tint)
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(tint.opacity(0.12), in: Capsule())
    }

    // MARK: - Esercizi in comune

    @ViewBuilder
    private func exercisesSection(left: WorkoutSession, right: WorkoutSession) -> some View {
        let rows = comparisonRows(left: left, right: right)

        VStack(alignment: .leading, spacing: 10) {
            Text("Esercizi")
                .font(.title3.bold())
                .padding(.top, 4)

            if rows.isEmpty {
                Text("Nessun esercizio completato in entrambe le sessioni.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .padding(18)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Palette.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(rows.enumerated()), id: \.element.id) { index, row in
                        link(row.exerciseID) {
                            comparisonRowView(row, left: left, right: right)
                        }

                        if index < rows.count - 1 {
                            Divider()
                                .padding(.leading, 66)
                        }
                    }
                }
                .background(Palette.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            }
        }
    }

    private func comparisonRowView(_ row: ComparisonRow, left: WorkoutSession, right: WorkoutSession) -> some View {
        let change = delta(from: row.left, to: row.right)

        return HStack(spacing: 12) {
            IconBadge(symbol: row.symbol, tint: row.category?.tint ?? Palette.accent, size: 40)

            VStack(alignment: .leading, spacing: 3) {
                Text(row.name)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                    .multilineTextAlignment(.leading)

                HStack(spacing: 10) {
                    Text("\(shortDate(left.startedAt)) · \(valueText(row.left))")
                    Text("\(shortDate(right.startedAt)) · \(valueText(row.right))")
                }
                .font(.caption)
                .foregroundStyle(.secondary)
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.75)
            }

            Spacer(minLength: 6)

            HStack(spacing: 3) {
                if let symbol = change.symbol {
                    Image(systemName: symbol)
                        .font(.caption.weight(.bold))
                }
                Text(change.text)
                    .font(.subheadline.weight(.semibold))
                    .monospacedDigit()
            }
            .foregroundStyle(change.tint)

            Image(systemName: "chevron.right")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.tertiary)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .contentShape(Rectangle())
    }

    // MARK: - Esercizi in una sola sessione

    @ViewBuilder
    private func singlesSection(left: WorkoutSession, right: WorkoutSession) -> some View {
        let rows = singleRows(left: left, right: right)

        if !rows.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                Text("Solo in una sessione")
                    .font(.title3.bold())
                    .padding(.top, 4)

                VStack(spacing: 0) {
                    ForEach(Array(rows.enumerated()), id: \.element.id) { index, row in
                        link(row.exerciseID) {
                            singleRowView(row)
                        }

                        if index < rows.count - 1 {
                            Divider()
                                .padding(.leading, 66)
                        }
                    }
                }
                .background(Palette.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            }
        }
    }

    private func singleRowView(_ row: SingleRow) -> some View {
        HStack(spacing: 12) {
            IconBadge(symbol: row.symbol, tint: row.category?.tint ?? Palette.accent, size: 40)

            VStack(alignment: .leading, spacing: 3) {
                Text(row.name)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                Text("Solo il \(shortDate(row.date))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer(minLength: 6)

            Image(systemName: "chevron.right")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.tertiary)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .contentShape(Rectangle())
    }

    // MARK: - Costruzione dei dati

    private func comparisonRows(left: WorkoutSession, right: WorkoutSession) -> [ComparisonRow] {
        var rows: [ComparisonRow] = []

        for entry in right.entries {
            guard let other = left.entries.first(where: { $0.exerciseID == entry.exerciseID }) else { continue }
            rows.append(
                ComparisonRow(
                    exerciseID: entry.exerciseID,
                    name: entry.name,
                    symbol: entry.symbol,
                    category: exercise(entry.exerciseID)?.category,
                    left: other,
                    right: entry
                )
            )
        }

        return rows
    }

    private func singleRows(left: WorkoutSession, right: WorkoutSession) -> [SingleRow] {
        var rows: [SingleRow] = []

        for entry in left.entries where !right.entries.contains(where: { $0.exerciseID == entry.exerciseID }) {
            rows.append(
                SingleRow(
                    exerciseID: entry.exerciseID,
                    name: entry.name,
                    symbol: entry.symbol,
                    category: exercise(entry.exerciseID)?.category,
                    date: left.startedAt
                )
            )
        }

        for entry in right.entries where !left.entries.contains(where: { $0.exerciseID == entry.exerciseID }) {
            rows.append(
                SingleRow(
                    exerciseID: entry.exerciseID,
                    name: entry.name,
                    symbol: entry.symbol,
                    category: exercise(entry.exerciseID)?.category,
                    date: right.startedAt
                )
            )
        }

        return rows.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    private func valueText(_ log: ExerciseLog) -> String {
        if log.reps > 0 { return "\(log.reps)" }
        return log.seconds.clockString
    }

    private func delta(from left: ExerciseLog, to right: ExerciseLog) -> Delta {
        if left.reps > 0 && right.reps > 0 {
            return changeLabel(right.reps - left.reps, unit: "rip")
        }
        if left.seconds > 0 && right.seconds > 0 {
            return changeLabel(right.seconds - left.seconds, unit: "s")
        }
        return Delta(text: "—", tint: .secondary, symbol: nil)
    }

    private func changeLabel(_ difference: Int, unit: String) -> Delta {
        guard difference != 0 else {
            return Delta(text: "—", tint: .secondary, symbol: nil)
        }

        let text = "\(difference > 0 ? "+" : "")\(difference) \(unit)"
        return Delta(
            text: text,
            tint: difference > 0 ? Palette.green : Palette.red,
            symbol: difference > 0 ? "arrow.up" : "arrow.down"
        )
    }

    private func percent(from start: Int, to end: Int) -> Int? {
        if start == 0 {
            return end == 0 ? 0 : nil
        }
        return Int(((Double(end - start) / Double(start)) * 100).rounded())
    }

    private func minutes(_ session: WorkoutSession) -> Int {
        session.durationSeconds / 60
    }

    private func exercise(_ id: String) -> Exercise? {
        exercises.first { $0.uid == id }
    }

    @ViewBuilder
    private func link<Content: View>(_ exerciseID: String, @ViewBuilder content: () -> Content) -> some View {
        if let exercise = exercise(exerciseID) {
            NavigationLink {
                ExerciseDetailView(exercise: exercise)
            } label: {
                content()
            }
            .buttonStyle(.plain)
        } else {
            content()
        }
    }

    // MARK: - Formattazione e caricamento

    private func dateLabel(_ date: Date) -> String {
        date.formatted(.dateTime.weekday(.wide).day().month(.abbreviated))
    }

    private func menuLabel(_ session: WorkoutSession) -> String {
        "\(dateLabel(session.startedAt)) · \(session.workoutTitle)"
    }

    private func shortDate(_ date: Date) -> String {
        date.formatted(.dateTime.day().month(.abbreviated))
    }

    private func resolve(_ id: UUID?) -> WorkoutSession? {
        guard let id else { return nil }
        return sessions.first { $0.uid == id }
    }

    private func loadDefaults() {
        guard !didLoad, sessions.count >= 2 else { return }
        didLoad = true
        rightID = sessions[0].uid
        leftID = sessions[1].uid
    }
}
