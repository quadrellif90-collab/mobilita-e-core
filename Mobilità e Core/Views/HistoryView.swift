//
//  HistoryView.swift
//  Mobilità e Core
//

import SwiftData
import SwiftUI

struct HistoryView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \WorkoutSession.startedAt, order: .reverse) private var sessions: [WorkoutSession]

    private struct DayGroup: Identifiable {
        let day: Date
        let sessions: [WorkoutSession]
        var id: Date { day }
    }

    private var groups: [DayGroup] {
        let calendar = Calendar.current
        let grouped = Dictionary(grouping: sessions) { calendar.startOfDay(for: $0.startedAt) }
        return grouped
            .map { DayGroup(day: $0.key, sessions: $0.value.sorted { $0.startedAt > $1.startedAt }) }
            .sorted { $0.day > $1.day }
    }

    private var activeDays: Set<Date> {
        SessionAnalytics.activeDays(from: sessions)
    }

    private var weeks: [[Date]] {
        SessionAnalytics.dayBlocks(weeks: 4)
    }

    private var month: (sessions: Int, minutes: Int, sets: Int) {
        SessionAnalytics.monthlyTotals(from: sessions)
    }

    var body: some View {
        NavigationStack {
            List {
                if sessions.isEmpty {
                    Section {
                        EmptyStateView(
                            title: "Ancora nessuna sessione",
                            message: "Completa il primo allenamento: qui trovi serie, ripetizioni e durata.",
                            symbol: "clock.arrow.circlepath"
                        )
                        .listRowInsets(EdgeInsets())
                        .listRowBackground(Color.clear)
                    }
                } else {
                    Section {
                        activityCard
                            .listRowInsets(EdgeInsets())
                            .listRowBackground(Color.clear)
                    }

                    Section {
                        NavigationLink {
                            WeeklyGoalsView()
                        } label: {
                            goalsLink
                        }

                        NavigationLink {
                            SessionCalendarView()
                        } label: {
                            calendarLink
                        }

                        NavigationLink {
                            SessionComparisonView()
                        } label: {
                            comparisonLink
                        }

                        NavigationLink {
                            PainDiaryView()
                        } label: {
                            painDiaryLink
                        }

                        NavigationLink {
                            ProgressPhotosView()
                        } label: {
                            photosLink
                        }

                        NavigationLink {
                            BodyMeasurementsView()
                        } label: {
                            measurementsLink
                        }

                        NavigationLink {
                            RecordsView()
                        } label: {
                            recordsLink
                        }

                        NavigationLink {
                            StatisticsView()
                        } label: {
                            statisticsLink
                        }
                    }

                    ForEach(groups) { group in
                        Section(dayTitle(group.day)) {
                            ForEach(group.sessions) { session in
                                NavigationLink {
                                    SessionDetailView(session: session)
                                } label: {
                                    SessionRow(session: session)
                                }
                            }
                            .onDelete { offsets in
                                delete(offsets, in: group.sessions)
                            }
                        }
                    }
                }
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .background(Palette.background)
            .navigationTitle("Storico")
        }
    }

    private var activityCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 10) {
                StatTile(value: "\(month.sessions)", label: "sessioni · mese")
                StatTile(value: "\(month.minutes)", label: "minuti")
                StatTile(value: "\(month.sets)", label: "serie")
            }

            VStack(alignment: .leading, spacing: 10) {
                Text("Attività delle ultime 4 settimane")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.secondary)

                VStack(spacing: 9) {
                    ForEach(Array(weeks.enumerated()), id: \.offset) { _, week in
                        HStack(spacing: 12) {
                            Text(weekLabel(week))
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                                .frame(width: 52, alignment: .leading)

                            HStack(spacing: 8) {
                                ForEach(week, id: \.self) { day in
                                    Circle()
                                        .fill(activeDays.contains(day) ? Palette.accent : Color.primary.opacity(0.10))
                                        .frame(width: 13, height: 13)
                                }
                            }

                            Spacer()
                        }
                    }
                }
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private var photosLink: some View {
        HStack(spacing: 14) {
            IconBadge(symbol: "photo.on.rectangle", tint: Palette.purple, size: 40)
            VStack(alignment: .leading, spacing: 2) {
                Text("Foto dei progressi")
                    .font(.subheadline.weight(.semibold))
                Text("Davanti e di lato, mese per mese")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
        .padding(.vertical, 4)
    }

    private var measurementsLink: some View {
        HStack(spacing: 14) {
            IconBadge(symbol: "ruler", tint: Palette.blue, size: 40)
            VStack(alignment: .leading, spacing: 2) {
                Text("Misure del corpo")
                    .font(.subheadline.weight(.semibold))
                Text("Peso e circonferenze, mese per mese")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
        .padding(.vertical, 4)
    }

    private var painDiaryLink: some View {
        HStack(spacing: 14) {
            IconBadge(symbol: "bandage", tint: Palette.rose, size: 40)
            VStack(alignment: .leading, spacing: 2) {
                Text("Diario del dolore")
                    .font(.subheadline.weight(.semibold))
                Text("Fastidio per distretto nelle ultime settimane")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
        .padding(.vertical, 4)
    }

    private var comparisonLink: some View {
        HStack(spacing: 14) {
            IconBadge(symbol: "arrow.left.arrow.right", tint: Palette.indigo, size: 40)
            VStack(alignment: .leading, spacing: 2) {
                Text("Confronto")
                    .font(.subheadline.weight(.semibold))
                Text("Due sessioni affiancate, esercizio per esercizio")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
        .padding(.vertical, 4)
    }

    private var goalsLink: some View {
        HStack(spacing: 14) {
            IconBadge(symbol: "target", tint: Palette.teal, size: 40)
            VStack(alignment: .leading, spacing: 2) {
                Text("Obiettivi")
                    .font(.subheadline.weight(.semibold))
                Text("Sessioni e minuti che vuoi fare ogni settimana")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
        .padding(.vertical, 4)
    }

    private var calendarLink: some View {
        HStack(spacing: 14) {
            IconBadge(symbol: "calendar", tint: Palette.teal, size: 40)
            VStack(alignment: .leading, spacing: 2) {
                Text("Calendario")
                    .font(.subheadline.weight(.semibold))
                Text("I giorni allenati, mese per mese")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
        .padding(.vertical, 4)
    }

    private var recordsLink: some View {
        HStack(spacing: 14) {
            IconBadge(symbol: "medal.fill", tint: Palette.amber, size: 40)
            VStack(alignment: .leading, spacing: 2) {
                Text("I tuoi record")
                    .font(.subheadline.weight(.semibold))
                Text("Meglio per esercizio, tempo totale e ultima volta")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
        .padding(.vertical, 4)
    }

    private var statisticsLink: some View {
        HStack(spacing: 14) {
            IconBadge(symbol: "chart.bar.xaxis", tint: Palette.blue, size: 40)
            VStack(alignment: .leading, spacing: 2) {
                Text("Statistiche")
                    .font(.subheadline.weight(.semibold))
                Text("Minuti, serie e ripetizioni per settimana e mese")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
        .padding(.vertical, 4)
    }

    private func weekLabel(_ week: [Date]) -> String {
        guard let first = week.first else { return "" }
        return first.formatted(.dateTime.day().month(.abbreviated))
    }

    private func dayTitle(_ date: Date) -> String {
        let calendar = Calendar.current
        if calendar.isDateInToday(date) { return "Oggi" }
        if calendar.isDateInYesterday(date) { return "Ieri" }
        return date.formatted(.dateTime.weekday(.wide).day().month(.wide))
    }

    private func delete(_ offsets: IndexSet, in group: [WorkoutSession]) {
        for offset in offsets where group.indices.contains(offset) {
            modelContext.delete(group[offset])
        }
        try? modelContext.save()
    }
}

struct SessionRow: View {
    let session: WorkoutSession

    private var detail: String {
        var parts = ["\(session.completedSets) serie"]
        if session.completedReps > 0 {
            parts.append("\(session.completedReps) rip")
        }
        parts.append(session.durationSeconds.clockString)
        return parts.joined(separator: " · ")
    }

    var body: some View {
        HStack(spacing: 14) {
            IconBadge(symbol: session.goal.symbol, tint: session.goal.tint, size: 40)
            VStack(alignment: .leading, spacing: 3) {
                Text(session.workoutTitle)
                    .font(.subheadline.weight(.semibold))
                Text(detail)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
            Spacer()
            Text(session.startedAt.formatted(date: .omitted, time: .shortened))
                .font(.caption2)
                .foregroundStyle(.tertiary)
                .monospacedDigit()
        }
        .padding(.vertical, 4)
    }
}
