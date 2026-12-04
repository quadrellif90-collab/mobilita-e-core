//
//  RecordsView.swift
//  Mobilità e Core
//

import SwiftData
import SwiftUI

struct RecordsView: View {
    @Query(sort: \WorkoutSession.startedAt, order: .reverse) private var sessions: [WorkoutSession]
    @Query(sort: \Exercise.name) private var exercises: [Exercise]

    @State private var district: MuscleDistrict?

    private var records: [ExerciseRecord] {
        let all = SessionAnalytics.records(from: sessions, exercises: exercises)
        guard let district else { return all }
        return all.filter { $0.district == district }
    }

    private var activeDays: Set<Date> {
        SessionAnalytics.activeDays(from: sessions)
    }

    private var streak: Int {
        SessionAnalytics.streak(from: sessions)
    }

    private var totalMinutes: Int {
        SessionAnalytics.totalMinutes(from: sessions)
    }

    private var sevenDays: [Date] {
        SessionAnalytics.lastSevenDays()
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                panorama
                recordsSection
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 28)
        }
        .background(Palette.background)
        .navigationTitle("I tuoi record")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                NavigationLink {
                    ExerciseComparisonView()
                } label: {
                    Image(systemName: "arrow.left.and.right")
                }
                .accessibilityLabel("Confronta esercizi")
            }
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button("Tutti i distretti") { district = nil }
                    ForEach(MuscleDistrict.allCases) { item in
                        Button(item.title) { district = item }
                    }
                } label: {
                    HStack(spacing: 5) {
                        Text(district?.title ?? "Tutti i distretti")
                        Image(systemName: "chevron.down")
                            .font(.caption2.weight(.bold))
                    }
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Palette.accent)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .background(Palette.inset, in: Capsule())
                }
            }
        }
    }

    // MARK: - Panoramica

    private var panorama: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("Panoramica")
                .font(.title3.bold())

            HStack(spacing: 10) {
                panoramaTile(value: "\(sessions.count)", label: "sessioni")
                panoramaTile(value: "\(totalMinutes)", label: "minuti")
                panoramaTile(value: "\(streak)", label: "giorni di fila")
            }

            VStack(alignment: .leading, spacing: 12) {
                Text("Attività negli ultimi 7 giorni")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.secondary)

                HStack(spacing: 0) {
                    ForEach(sevenDays, id: \.self) { day in
                        VStack(spacing: 8) {
                            Circle()
                                .fill(activeDays.contains(day) ? Palette.accent : Color.clear)
                                .overlay {
                                    Circle()
                                        .stroke(
                                            activeDays.contains(day) ? Color.clear : Color.primary.opacity(0.18),
                                            lineWidth: 1.5
                                        )
                                }
                                .frame(width: 24, height: 24)
                            Text(weekdayLabel(day))
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity)
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel(
                            "\(weekdayLabel(day)), \(activeDays.contains(day) ? "allenato" : "riposo")"
                        )
                    }
                }
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    private func panoramaTile(value: String, label: String) -> some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.system(.largeTitle, design: .rounded).weight(.bold))
                .foregroundStyle(Palette.accent)
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(label)
                .font(.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .padding(.horizontal, 6)
        .background(Palette.accent.opacity(0.10), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    // MARK: - Record per esercizio

    private var recordsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("I tuoi record per esercizio")
                .font(.title3.bold())

            if records.isEmpty {
                EmptyStateView(
                    title: "Nessun record",
                    message: "Completa un allenamento per vedere i tuoi record per esercizio.",
                    symbol: "medal"
                )
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(records.enumerated()), id: \.element.id) { index, record in
                        recordRow(record)
                        if index < records.count - 1 {
                            Divider()
                                .padding(.leading, 74)
                        }
                    }
                }
                .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            }
        }
    }

    private func recordRow(_ record: ExerciseRecord) -> some View {
        NavigationLink {
            if let exercise = exercises.first(where: { $0.uid == record.exerciseID }) {
                ExerciseDetailView(exercise: exercise)
            } else {
                EmptyStateView(
                    title: record.name,
                    message: "L'esercizio non è più in libreria, ma il record resta.",
                    symbol: "questionmark.circle"
                )
                .padding(24)
            }
        } label: {
            HStack(spacing: 14) {
                IconBadge(symbol: record.symbol, tint: record.category.tint, size: 44)

                VStack(alignment: .leading, spacing: 3) {
                    Text(record.name)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                        .multilineTextAlignment(.leading)

                    HStack(spacing: 5) {
                        Text("ultima volta: \(lastLabel(record.lastDate))")
                        Text("·")
                        Text(record.totalsText)
                            .monospacedDigit()
                        if let weight = record.weightText {
                            Text("·")
                            Text(weight)
                        }
                    }
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)

                    if let oneMax = record.oneMaxText {
                        Text(oneMax)
                            .font(.caption2)
                            .foregroundStyle(Palette.accent)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                    }
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 1) {
                    Text(record.primaryValue)
                        .font(.title3.bold())
                        .monospacedDigit()
                    Text(record.primaryUnit)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }

                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    // MARK: - Formattazione

    private func weekdayLabel(_ date: Date) -> String {
        date.formatted(.dateTime.weekday(.short)).capitalized
    }

    private func lastLabel(_ date: Date) -> String {
        let calendar = Calendar.current
        if calendar.isDateInToday(date) { return "oggi" }
        if calendar.isDateInYesterday(date) { return "ieri" }

        let days = calendar.dateComponents(
            [.day],
            from: calendar.startOfDay(for: date),
            to: calendar.startOfDay(for: Date())
        ).day ?? 0

        if days > 1, days < 7 {
            return "\(days) giorni fa"
        }
        return date.formatted(.dateTime.day().month(.abbreviated))
    }
}
