//
//  WeekOverviewView.swift
//  Mobilità e Core
//

import SwiftData
import SwiftUI

struct WeekOverviewView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var workouts: [Workout]
    @Query(sort: \WorkoutSession.startedAt, order: .reverse) private var sessions: [WorkoutSession]

    @State private var weekOffset = 0
    @State private var program: [Int: UUID] = [:]
    @State private var assignTarget: AssignTarget?
    @State private var showLighten = false

    private struct AssignTarget: Identifiable {
        let day: Int
        var id: Int { day }
    }

    private var calendar: Calendar {
        var calendar = Calendar.current
        calendar.firstWeekday = 2
        return calendar
    }

    // MARK: - Dati

    private var weekStart: Date {
        let start = calendar.dateInterval(of: .weekOfYear, for: Date())?.start ?? Date()
        return calendar.date(byAdding: .weekOfYear, value: weekOffset, to: start) ?? start
    }

    private var days: [Date] {
        (0..<7).compactMap { calendar.date(byAdding: .day, value: $0, to: weekStart) }
    }

    private var plannedWorkouts: [Workout] {
        days.compactMap { workout(on: $0) }
    }

    private var sortedWorkouts: [Workout] {
        workouts.sorted { first, second in
            if first.isPreset != second.isPreset { return !first.isPreset }
            return first.title.localizedCaseInsensitiveCompare(second.title) == .orderedAscending
        }
    }

    private var weekMinutes: Int {
        plannedWorkouts.reduce(0) { $0 + $1.estimatedMinutes }
    }

    private func workout(on day: Date) -> Workout? {
        guard let index = dayIndex(of: day) else { return nil }
        guard let uid = program[index] else { return nil }
        return workouts.first { $0.uid == uid }
    }

    private func dayIndex(of day: Date) -> Int? {
        days.firstIndex { calendar.isDate($0, inSameDayAs: day) }
    }

    private func isToday(_ day: Date) -> Bool {
        weekOffset == 0 && calendar.isDateInToday(day)
    }

    private var weekTitle: String {
        guard let first = days.first, let last = days.last else { return "" }
        let firstDay = calendar.component(.day, from: first)
        let lastDay = calendar.component(.day, from: last)

        if calendar.isDate(first, equalTo: last, toGranularity: .month) {
            return "\(firstDay) – \(lastDay) \(last.formatted(.dateTime.month(.wide)))"
        }

        let firstMonth = first.formatted(.dateTime.month(.abbreviated))
        let lastMonth = last.formatted(.dateTime.month(.abbreviated))
        return "\(firstDay) \(firstMonth) – \(lastDay) \(lastMonth)"
    }

    private var summaryLabel: String {
        weekOffset == 0 ? "QUESTA SETTIMANA" : "SETTIMANA"
    }

    // MARK: - Vista

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                summaryCard
                daysCard
                footerCard
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 28)
        }
        .background(Palette.background)
        .navigationTitle("La settimana")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button {
                    weekOffset -= 1
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(Palette.accent)
                        .frame(width: 34, height: 34)
                        .background(Color.primary.opacity(0.06), in: Circle())
                }
                .accessibilityLabel("Settimana prima")
            }

            ToolbarItem(placement: .principal) {
                Text(weekTitle)
                    .font(.subheadline.weight(.semibold))
                    .padding(.horizontal, 14)
                    .padding(.vertical, 6)
                    .background(Color.primary.opacity(0.05), in: Capsule())
            }

            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    weekOffset += 1
                } label: {
                    Image(systemName: "chevron.right")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(Palette.accent)
                        .frame(width: 34, height: 34)
                        .background(Color.primary.opacity(0.06), in: Circle())
                }
                .accessibilityLabel("Settimana dopo")
            }
        }
        .onAppear {
            program = WeeklyProgram.load()
        }
        .sheet(item: $assignTarget) { target in
            assignSheet(day: target.day)
        }
        .confirmationDialog(
            "Alleggerire i giorni che restano?",
            isPresented: $showLighten,
            titleVisibility: .visible
        ) {
            Button("Alleggerisci") { lightenWeek() }
            Button("Annulla", role: .cancel) { }
        } message: {
            Text("Le schede di oggi e dei prossimi giorni diventano copie con una serie in meno. Le originali restano nelle tue schede.")
        }
    }

    // MARK: - Riepilogo

    private var summaryCard: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(summaryLabel)
                .font(.caption.weight(.semibold))
                .kerning(0.8)
                .foregroundStyle(.secondary)

            Text(plannedWorkouts.count == 1 ? "1 allenamento" : "\(plannedWorkouts.count) allenamenti")
                .font(.system(size: 34, weight: .bold, design: .rounded))
                .foregroundStyle(Palette.accent)
                .lineLimit(1)
                .minimumScaleFactor(0.7)

            Text("\(weekMinutes) minuti in tutto")
                .font(.headline)
                .foregroundStyle(.secondary)
                .monospacedDigit()
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    // MARK: - Giorni

    private var daysCard: some View {
        VStack(spacing: 0) {
            ForEach(Array(days.enumerated()), id: \.offset) { index, day in
                dayRow(index: index, day: day)

                if index < days.count - 1 {
                    Divider()
                        .padding(.leading, 16)
                }
            }
        }
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    @ViewBuilder
    private func dayRow(index: Int, day: Date) -> some View {
        let workout = workout(on: day)
        let today = isToday(day)

        if let workout {
            NavigationLink {
                WorkoutDetailView(workout: workout)
            } label: {
                rowLabel(index: index, day: day, workout: workout, today: today)
            }
            .buttonStyle(.plain)
            .contextMenu {
                Button {
                    assignTarget = AssignTarget(day: index)
                } label: {
                    Label("Cambia scheda", systemImage: "arrow.triangle.2.circlepath")
                }
                Button(role: .destructive) {
                    assign(day: index, uid: nil)
                } label: {
                    Label("Segna come riposo", systemImage: "sofa")
                }
            }
        } else {
            Button {
                assignTarget = AssignTarget(day: index)
            } label: {
                rowLabel(index: index, day: day, workout: nil, today: today)
            }
            .buttonStyle(.plain)
        }
    }

    private func rowLabel(index: Int, day: Date, workout: Workout?, today: Bool) -> some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(ProgramDay(rawValue: index)?.name ?? "")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(today ? Palette.accent : Color.primary)

                Text(today ? "Oggi" : day.formatted(.dateTime.day().month(.abbreviated)))
                    .font(.caption)
                    .foregroundStyle(today ? Palette.accent : Color.secondary)
            }
            .frame(width: 78, alignment: .leading)

            IconBadge(
                symbol: workout?.goal.symbol ?? "sofa",
                tint: workout?.goal.tint ?? Color.secondary,
                size: 40
            )

            VStack(alignment: .leading, spacing: 3) {
                Text(workout?.title ?? "Riposo")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(workout == nil ? Color.secondary : Color.primary)
                    .lineLimit(1)

                Text(workout.map(detailText) ?? "Nessun allenamento")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Spacer(minLength: 6)

            Text(workout.map { "\($0.estimatedMinutes) min" } ?? "–")
                .font(.caption)
                .foregroundStyle(today ? Palette.accent : Color.secondary)
                .monospacedDigit()

            Image(systemName: "chevron.right")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.tertiary)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(today ? Palette.accent.opacity(0.08) : Color.clear)
        .contentShape(Rectangle())
    }

    private func detailText(_ workout: Workout) -> String {
        guard let block = workout.blocks.first else {
            return "\(workout.setCount) serie"
        }

        var parts = ["\(block.sets) serie"]

        if block.mode == .reps {
            parts.append("\(block.reps) rip")
        } else {
            parts.append("\(block.workSeconds) s")
        }

        parts.append("recupero \(block.restSeconds) s")
        return parts.joined(separator: " · ")
    }

    // MARK: - Nota

    private var footerCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 14) {
                IconBadge(symbol: "calendar", tint: Palette.accent, size: 40)

                Text("Tocca un giorno per aprire la scheda o cambiarla.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)

                Spacer(minLength: 0)
            }

            if lightenCount > 0 {
                Button {
                    showLighten = true
                } label: {
                    Label(
                        "Alleggerisci i giorni che restano (\(lightenCount))",
                        systemImage: "arrow.down.right.circle"
                    )
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .controlSize(.large)
                .buttonBorderShape(.capsule)
                .tint(Palette.accent)

                Text("Quando il recupero è basso o il fastidio alto: le schede vengono copiate con una serie in meno, le originali restano in Schede.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    // MARK: - Assegnazione

    private func assignSheet(day: Int) -> some View {
        NavigationStack {
            List {
                Section {
                    Button {
                        assign(day: day, uid: nil)
                    } label: {
                        Label("Riposo", systemImage: "sofa")
                            .foregroundStyle(program[day] == nil ? Palette.accent : Color.primary)
                    }
                } footer: {
                    Text("Scegli la scheda che vuoi fare questo giorno.")
                }

                Section("Le tue schede") {
                    ForEach(sortedWorkouts.filter { !$0.isPreset }) { workout in
                        assignRow(day: day, workout: workout)
                    }
                }

                Section("Schede predefinite") {
                    ForEach(sortedWorkouts.filter(\.isPreset)) { workout in
                        assignRow(day: day, workout: workout)
                    }
                }
            }
            .navigationTitle(ProgramDay(rawValue: day)?.name ?? "Giorno")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Chiudi") { assignTarget = nil }
                }
            }
        }
    }

    private func assignRow(day: Int, workout: Workout) -> some View {
        Button {
            assign(day: day, uid: workout.uid)
        } label: {
            HStack(spacing: 12) {
                IconBadge(symbol: workout.goal.symbol, tint: workout.goal.tint, size: 36)

                VStack(alignment: .leading, spacing: 2) {
                    Text(workout.title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                    Text("\(workout.setCount) serie · circa \(workout.estimatedMinutes) min")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                if program[day] == workout.uid {
                    Image(systemName: "checkmark")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(Palette.accent)
                }
            }
        }
    }

    // MARK: - Alleggerisci

    /// Quanti giorni della settimana in corso hanno una scheda da alleggerire.
    private var lightenCount: Int {
        guard weekOffset == 0 else { return 0 }

        let today = WeeklyProgram.todayIndex()
        return (today...6).filter { program[$0] != nil }.count
    }

    private func lightenWeek() {
        let today = WeeklyProgram.todayIndex()
        let result = WeekAdapter.lighten(program: program, workouts: workouts, from: today)
        guard !result.workouts.isEmpty else { return }

        for workout in result.workouts {
            modelContext.insert(workout)
        }
        try? modelContext.save()

        WeeklyProgram.save(result.program)
        program = result.program

        TodayWidgetStore.update(workouts: workouts + result.workouts, program: program, sessions: sessions)
        Task { await ProgramReminders.schedule(workouts: workouts, program: program) }
    }

    private func assign(day: Int, uid: UUID?) {
        var updated = WeeklyProgram.load()

        if let uid {
            updated[day] = uid
        } else {
            updated.removeValue(forKey: day)
        }

        WeeklyProgram.save(updated)
        program = updated
        TodayWidgetStore.update(workouts: workouts, program: updated, sessions: sessions)
        Task { await ProgramReminders.schedule(workouts: workouts, program: updated) }
        assignTarget = nil
    }
}
