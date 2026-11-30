//
//  SessionCalendarView.swift
//  Mobilità e Core
//

import SwiftData
import SwiftUI

struct SessionCalendarView: View {
    @Query(sort: \WorkoutSession.startedAt, order: .reverse) private var sessions: [WorkoutSession]

    @State private var displayedMonth: Date = Date()
    @State private var selectedDay: Date = Calendar.current.startOfDay(for: Date())

    private struct GridDay: Identifiable {
        let date: Date
        let dayNumber: Int
        let isCurrentMonth: Bool
        var id: Date { date }
    }

    private var calendar: Calendar {
        Calendar.current
    }

    private var weekdaySymbols: [String] {
        ["L", "M", "M", "G", "V", "S", "D"]
    }

    private var columns: [GridItem] {
        Array(repeating: GridItem(.flexible(), spacing: 2), count: 7)
    }

    private var sessionsByDay: [Date: [WorkoutSession]] {
        Dictionary(grouping: sessions) { calendar.startOfDay(for: $0.startedAt) }
    }

    private var grid: [GridDay] {
        makeGrid(for: displayedMonth)
    }

    private var monthSessions: [WorkoutSession] {
        guard let interval = calendar.dateInterval(of: .month, for: displayedMonth) else { return [] }
        return sessions.filter { interval.contains($0.startedAt) }
    }

    private var selectedSessions: [WorkoutSession] {
        (sessionsByDay[calendar.startOfDay(for: selectedDay)] ?? [])
            .sorted { $0.startedAt > $1.startedAt }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                monthCard
                daySection
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 24)
        }
        .background(Palette.background)
        .navigationTitle("Calendario")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button {
                    goToToday()
                } label: {
                    Text("Oggi")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Palette.accent)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 6)
                        .background(Palette.accent.opacity(0.12), in: Capsule())
                }
            }
        }
    }

    // MARK: - Mese

    private var monthCard: some View {
        VStack(spacing: 14) {
            HStack {
                Button {
                    changeMonth(by: -1)
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Palette.accent)
                        .frame(width: 32, height: 32)
                }
                .buttonStyle(.plain)

                Spacer()

                Text(monthTitle)
                    .font(.title3.bold())

                Spacer()

                Button {
                    changeMonth(by: 1)
                } label: {
                    Image(systemName: "chevron.right")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Palette.accent)
                        .frame(width: 32, height: 32)
                }
                .buttonStyle(.plain)
            }

            weekdayHeader

            LazyVGrid(columns: columns, spacing: 10) {
                ForEach(grid) { day in
                    dayCell(day)
                }
            }

            Text(monthSummary)
                .font(.footnote)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .center)
                .padding(.top, 4)
        }
        .padding(18)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private var weekdayHeader: some View {
        HStack(spacing: 0) {
            ForEach(Array(weekdaySymbols.enumerated()), id: \.offset) { _, symbol in
                Text(symbol)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity)
            }
        }
    }

    private func dayCell(_ day: GridDay) -> some View {
        let hasSessions = day.isCurrentMonth && !(sessionsByDay[calendar.startOfDay(for: day.date)] ?? []).isEmpty
        let isToday = calendar.isDateInToday(day.date)
        let isSelected = calendar.isDate(day.date, inSameDayAs: selectedDay)

        return Button {
            tap(day)
        } label: {
            Text("\(day.dayNumber)")
                .font(.subheadline.weight(isSelected || hasSessions ? .semibold : .regular))
                .foregroundStyle(textColor(day: day, hasSessions: hasSessions, isToday: isToday, isSelected: isSelected))
                .frame(width: isSelected ? 40 : 34, height: isSelected ? 40 : 34)
                .background {
                    if isSelected || hasSessions {
                        Circle().fill(Palette.accent)
                    }
                }
                .overlay {
                    if isToday {
                        Circle()
                            .stroke(Palette.accent, lineWidth: 1.5)
                            .padding(-3)
                    }
                }
                .frame(maxWidth: .infinity)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func textColor(day: GridDay, hasSessions: Bool, isToday: Bool, isSelected: Bool) -> Color {
        if isSelected || hasSessions { return .white }
        if !day.isCurrentMonth { return Color.secondary.opacity(0.6) }
        if isToday { return Palette.accent }
        return .primary
    }

    // MARK: - Giorno scelto

    private var daySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(selectedTitle)
                .font(.title3.bold())
                .fixedSize(horizontal: false, vertical: true)

            if selectedSessions.isEmpty {
                Text("Nessuna sessione in questo giorno.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(18)
                    .background(Palette.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(selectedSessions.enumerated()), id: \.element.id) { index, session in
                        NavigationLink {
                            SessionDetailView(session: session)
                        } label: {
                            sessionRow(session)
                        }
                        .buttonStyle(.plain)

                        if index < selectedSessions.count - 1 {
                            Divider()
                                .padding(.leading, 74)
                        }
                    }
                }
                .background(Palette.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            }
        }
    }

    private func sessionRow(_ session: WorkoutSession) -> some View {
        HStack(spacing: 14) {
            IconBadge(symbol: session.goal.symbol, tint: session.goal.tint, size: 44)

            VStack(alignment: .leading, spacing: 3) {
                Text(session.workoutTitle)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                Text(detailText(session))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }

            Spacer()

            Image(systemName: "chevron.right")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.tertiary)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .contentShape(Rectangle())
    }

    private func detailText(_ session: WorkoutSession) -> String {
        "\(session.durationSeconds / 60) min · \(session.completedSets) serie · \(session.completedReps) rip"
    }

    // MARK: - Testi

    private var monthTitle: String {
        capitalizeFirst(displayedMonth.formatted(.dateTime.month(.wide).year()))
    }

    private var monthSummary: String {
        let monthName = capitalizeFirst(displayedMonth.formatted(.dateTime.month(.wide)))
        let count = monthSessions.count
        guard count > 0 else { return "\(monthName): nessuna sessione" }

        let minutes = monthSessions.reduce(0) { $0 + $1.durationSeconds } / 60
        let sessionText = count == 1 ? "1 sessione" : "\(count) sessioni"
        return "\(monthName): \(sessionText) · \(minutes) minuti"
    }

    private var selectedTitle: String {
        capitalizeFirst(selectedDay.formatted(.dateTime.weekday(.wide).day().month(.wide)))
    }

    private func capitalizeFirst(_ text: String) -> String {
        guard let first = text.first else { return text }
        return first.uppercased() + text.dropFirst()
    }

    // MARK: - Azioni

    private func makeGrid(for month: Date) -> [GridDay] {
        guard let interval = calendar.dateInterval(of: .month, for: month) else { return [] }

        let firstDay = interval.start
        let weekday = calendar.component(.weekday, from: firstDay)
        let offset = (weekday + 5) % 7
        guard let gridStart = calendar.date(byAdding: .day, value: -offset, to: firstDay) else { return [] }

        var days: [GridDay] = []
        for index in 0..<42 {
            guard let date = calendar.date(byAdding: .day, value: index, to: gridStart) else { continue }
            days.append(
                GridDay(
                    date: date,
                    dayNumber: calendar.component(.day, from: date),
                    isCurrentMonth: calendar.isDate(date, equalTo: firstDay, toGranularity: .month)
                )
            )
        }
        return days
    }

    private func tap(_ day: GridDay) {
        selectedDay = calendar.startOfDay(for: day.date)

        if !day.isCurrentMonth {
            displayedMonth = calendar.dateInterval(of: .month, for: day.date)?.start ?? displayedMonth
        }
    }

    private func changeMonth(by value: Int) {
        guard
            let newMonth = calendar.date(byAdding: .month, value: value, to: displayedMonth),
            let interval = calendar.dateInterval(of: .month, for: newMonth)
        else { return }

        displayedMonth = interval.start

        if calendar.isDate(Date(), equalTo: interval.start, toGranularity: .month) {
            selectedDay = calendar.startOfDay(for: Date())
        } else {
            selectedDay = interval.start
        }
    }

    private func goToToday() {
        displayedMonth = calendar.dateInterval(of: .month, for: Date())?.start ?? Date()
        selectedDay = calendar.startOfDay(for: Date())
    }
}
