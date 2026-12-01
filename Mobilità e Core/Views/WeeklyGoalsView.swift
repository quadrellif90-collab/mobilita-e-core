//
//  WeeklyGoalsView.swift
//  Mobilità e Core
//

import SwiftData
import SwiftUI

struct WeeklyGoalsView: View {
    @Query(sort: \WorkoutSession.startedAt, order: .reverse) private var sessions: [WorkoutSession]

    @AppStorage("weeklySessionGoal") private var sessionGoal = 4
    @AppStorage("weeklyMinuteGoal") private var minuteGoal = 240

    @State private var challengeRecords: [WeeklyChallenge] = []

    private struct WeekSummary: Identifiable {
        let start: Date
        let sessions: Int
        let minutes: Int
        var id: Date { start }
    }

    private var calendar: Calendar {
        var calendar = Calendar.current
        calendar.firstWeekday = 2
        return calendar
    }

    // MARK: - Sfida della settimana

    private var challengeCard: some View {
        NavigationLink {
            WeeklyChallengeView()
        } label: {
            HStack(spacing: 14) {
                IconBadge(symbol: "flag", tint: Palette.accent, size: 44)

                VStack(alignment: .leading, spacing: 3) {
                    Text("Sfida della settimana")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                    Text(challengeStatus)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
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

    private var challengeStatus: String {
        guard let start = ChallengePlanner.weekInterval(offset: 0)?.start else {
            return "Proposta sulle ultime quattro settimane"
        }

        if let record = challengeRecords.first(where: {
            ChallengePlanner.calendar.isDate($0.weekStart, inSameDayAs: start)
        }) {
            let value = ChallengePlanner.result(for: record, sessions: sessions)
            return "In corso: \(value) di \(record.target) \(record.kind.unit)"
        }

        if let ignoredStart = ChallengeStore.ignoredWeekStart,
           ChallengePlanner.calendar.isDate(ignoredStart, inSameDayAs: start) {
            return "Ignorata questa settimana"
        }

        if let proposal = ChallengePlanner.proposal(sessions: sessions) {
            return "Proposta: \(proposal.target) \(proposal.kind.unit) questa settimana"
        }

        return "Completa qualche settimana per ricevere una sfida"
    }

    private var currentWeek: WeekSummary {
        summary(for: 0)
    }

    private var lastWeek: WeekSummary {
        summary(for: -1)
    }

    private var previousWeeks: [WeekSummary] {
        [-1, -2, -3, -4].map { summary(for: $0) }
    }

    private var sessionProgress: Double {
        min(1, Double(currentWeek.sessions) / Double(max(1, sessionGoal)))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                progressCard
                goalsCard
                challengeCard
                weeksCard
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 28)
        }
        .background(Palette.background)
        .onAppear {
            challengeRecords = ChallengeStore.load()
        }
        .navigationTitle("Obiettivi")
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
        }
    }

    // MARK: - Progresso

    private var progressCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Il tuo progresso")
                .font(.title3.bold())

            HStack(alignment: .center, spacing: 10) {
                progressTile(value: "\(currentWeek.minutes)", label: "minuti fatti")
                ring
                progressTile(value: "\(minuteGoal)", label: "obiettivo")
            }

            Divider()

            HStack(spacing: 8) {
                Image(systemName: deltaSymbol)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(deltaTint)

                Text("Settimana scorsa: \(lastWeek.sessions) sessioni · \(lastWeek.minutes) min")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)

                Spacer(minLength: 4)

                Text(deltaText)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(deltaTint)
                    .monospacedDigit()
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private func progressTile(value: String, label: String) -> some View {
        VStack(spacing: 3) {
            Text(value)
                .font(.system(size: 30, weight: .bold, design: .rounded))
                .foregroundStyle(Palette.accent)
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.7)

            Text(label)
                .font(.footnote)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .background(Palette.accent.opacity(0.10), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private var ring: some View {
        ZStack {
            Circle()
                .stroke(Palette.accent.opacity(0.15), lineWidth: 12)

            Circle()
                .trim(from: 0, to: sessionProgress)
                .stroke(Palette.accent, style: StrokeStyle(lineWidth: 12, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(.snappy, value: sessionProgress)

            VStack(spacing: 2) {
                Text("\(currentWeek.sessions) di \(max(1, sessionGoal))")
                    .font(.system(size: 20, weight: .bold))
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)

                Text("sessioni")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(width: 128, height: 128)
    }

    private var deltaText: String {
        guard lastWeek.sessions > 0 else { return "" }
        if sessionDelta == 0 { return "come la scorsa" }
        return sessionDelta > 0 ? "+\(sessionDelta) sessioni" : "\(sessionDelta) sessioni"
    }

    private var sessionDelta: Int {
        currentWeek.sessions - lastWeek.sessions
    }

    private var deltaSymbol: String {
        if lastWeek.sessions == 0 || sessionDelta == 0 { return "equal.circle" }
        return sessionDelta > 0 ? "arrow.up.right" : "arrow.down.right"
    }

    private var deltaTint: Color {
        if lastWeek.sessions == 0 || sessionDelta == 0 { return .secondary }
        return sessionDelta > 0 ? Palette.green : Palette.orange
    }

    // MARK: - Obiettivi

    private var goalsCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("I tuoi obiettivi")
                .font(.title3.bold())

            goalRow(
                symbol: "figure.strengthtraining.functional",
                tint: Palette.blue,
                title: "Sessioni a settimana",
                subtitle: "Quante sessioni vuoi completare?",
                value: "\(sessionGoal)",
                canDecrement: sessionGoal > 1,
                canIncrement: sessionGoal < 14,
                decrement: { changeSessionGoal(-1) },
                increment: { changeSessionGoal(1) }
            )

            Divider()

            goalRow(
                symbol: "clock",
                tint: Palette.green,
                title: "Minuti a settimana",
                subtitle: "Quanto tempo vuoi dedicare?",
                value: "\(minuteGoal)",
                canDecrement: minuteGoal > 30,
                canIncrement: minuteGoal < 900,
                decrement: { changeMinuteGoal(-30) },
                increment: { changeMinuteGoal(30) }
            )
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private func goalRow(
        symbol: String,
        tint: Color,
        title: String,
        subtitle: String,
        value: String,
        canDecrement: Bool,
        canIncrement: Bool,
        decrement: @escaping () -> Void,
        increment: @escaping () -> Void
    ) -> some View {
        HStack(spacing: 12) {
            IconBadge(symbol: symbol, tint: tint, size: 44)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.headline)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 6)

            HStack(spacing: 8) {
                stepButton(symbol: "minus", enabled: canDecrement, action: decrement)

                Text(value)
                    .font(.title3.bold())
                    .monospacedDigit()
                    .frame(minWidth: 46)
                    .minimumScaleFactor(0.8)

                stepButton(symbol: "plus", enabled: canIncrement, action: increment)
            }
        }
        .padding(.vertical, 4)
    }

    private func stepButton(symbol: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Palette.accent)
                .frame(width: 34, height: 34)
                .background(Palette.inset, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
        .opacity(enabled ? 1 : 0.35)
    }

    // MARK: - Ultime settimane

    private var weeksCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Ultime settimane")
                .font(.title3.bold())

            VStack(spacing: 0) {
                ForEach(Array(previousWeeks.enumerated()), id: \.element.id) { index, week in
                    weekRow(week)

                    if index < previousWeeks.count - 1 {
                        Divider()
                    }
                }
            }

            Text("Gli obiettivi si azzerano ogni lunedì.")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private func weekRow(_ week: WeekSummary) -> some View {
        let achieved = week.sessions >= sessionGoal

        return HStack(spacing: 10) {
            Text(weekLabel(week.start))
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .frame(width: 96, alignment: .leading)

            Text("\(week.sessions) sessioni · \(week.minutes) min")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.85)

            Spacer(minLength: 4)

            Image(systemName: achieved ? "checkmark.circle.fill" : "circle")
                .font(.title3)
                .foregroundStyle(achieved ? Palette.accent : Color.secondary.opacity(0.35))
        }
        .padding(.vertical, 11)
    }

    // MARK: - Dati

    private func summary(for offset: Int) -> WeekSummary {
        guard let interval = weekInterval(offset: offset) else {
            return WeekSummary(start: Date(), sessions: 0, minutes: 0)
        }

        let matching = sessions.filter { interval.contains($0.startedAt) }
        return WeekSummary(
            start: interval.start,
            sessions: matching.count,
            minutes: matching.reduce(0) { $0 + $1.durationSeconds } / 60
        )
    }

    private func weekInterval(offset: Int) -> DateInterval? {
        guard
            let currentStart = calendar.dateInterval(of: .weekOfYear, for: Date())?.start,
            let start = calendar.date(byAdding: .weekOfYear, value: offset, to: currentStart)
        else { return nil }

        return calendar.dateInterval(of: .weekOfYear, for: start)
    }

    private func weekLabel(_ date: Date) -> String {
        let text = date.formatted(.dateTime.weekday(.short).day().month(.abbreviated))
        guard let first = text.first else { return text }
        return first.uppercased() + text.dropFirst()
    }

    // MARK: - Azioni

    private func changeSessionGoal(_ delta: Int) {
        withAnimation(.snappy) {
            sessionGoal = min(14, max(1, sessionGoal + delta))
        }
    }

    private func changeMinuteGoal(_ delta: Int) {
        withAnimation(.snappy) {
            minuteGoal = min(900, max(30, minuteGoal + delta))
        }
    }
}
