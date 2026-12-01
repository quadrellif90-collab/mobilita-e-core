//
//  WeeklyChallengeView.swift
//  Mobilità e Core
//

import SwiftData
import SwiftUI

struct WeeklyChallengeView: View {
    @Query(sort: \WorkoutSession.startedAt, order: .reverse) private var sessions: [WorkoutSession]

    @State private var records: [WeeklyChallenge] = []
    @State private var ignoredWeekStart: Date?
    @State private var didLoad = false

    // MARK: - Dati derivati

    private var currentStart: Date? {
        ChallengePlanner.weekInterval(offset: 0)?.start
    }

    private var proposal: (kind: WeeklyChallenge.Kind, target: Int, baseline: Int)? {
        ChallengePlanner.proposal(sessions: sessions)
    }

    private var record: WeeklyChallenge? {
        guard let currentStart else { return nil }
        return records.first { ChallengePlanner.calendar.isDate($0.weekStart, inSameDayAs: currentStart) }
    }

    private var isIgnored: Bool {
        guard
            let currentStart,
            let ignoredStart = ignoredWeekStart
        else { return false }

        return ChallengePlanner.calendar.isDate(ignoredStart, inSameDayAs: currentStart)
    }

    private var activeKind: WeeklyChallenge.Kind? {
        record?.kind ?? proposal?.kind
    }

    private var activeTarget: Int? {
        record?.target ?? proposal?.target
    }

    private var activeBaseline: Int? {
        record?.baseline ?? proposal?.baseline
    }

    private var deadlineText: String {
        guard let start = currentStart, let deadline = ChallengePlanner.deadline(for: start) else {
            return "domenica alle 23:59"
        }
        return "\(deadline.formatted(.dateTime.weekday(.wide).day().month(.abbreviated))) alle 23:59"
    }

    private var lastWeekValue: Int {
        guard
            let interval = ChallengePlanner.weekInterval(offset: -1),
            let kind = activeKind
        else { return 0 }

        return ChallengePlanner.value(kind: kind, sessions: sessions.filter { interval.contains($0.startedAt) })
    }

    private var pastRecords: [WeeklyChallenge] {
        guard let currentStart else { return [] }

        return records
            .filter { $0.weekStart < currentStart }
            .sorted { $0.weekStart > $1.weekStart }
    }

    // MARK: - Vista

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                challengeCard
                infoCard
                historyCard
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 28)
        }
        .background(Palette.background)
        .navigationTitle("Sfida")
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
        .task {
            guard !didLoad else { return }
            didLoad = true
            records = ChallengeStore.load()
            ignoredWeekStart = ChallengeStore.ignoredWeekStart
        }
    }

    // MARK: - Sfida

    @ViewBuilder
    private var challengeCard: some View {
        if let kind = activeKind, let target = activeTarget, let baseline = activeBaseline {
            VStack(alignment: .leading, spacing: 18) {
                header

                ring(kind: kind, target: target)

                Text("\(lastWeekValue) \(kind.unit) la scorsa settimana")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .center)

                Divider()

                HStack(alignment: .center, spacing: 12) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Chiediti di più")
                            .font(.subheadline.weight(.semibold))
                        Text(askText(kind: kind, target: target, baseline: baseline))
                            .font(.system(size: 24, weight: .bold, design: .rounded))
                            .foregroundStyle(Palette.accent)
                    }

                    Spacer(minLength: 6)

                    if record == nil, !isIgnored {
                        acceptButton(kind: kind, target: target, baseline: baseline)
                        ignoreButton
                    }
                }

                Divider()

                HStack(spacing: 12) {
                    IconBadge(symbol: "calendar", tint: .secondary, size: 44)

                    VStack(alignment: .leading, spacing: 2) {
                        Text("Scadenza")
                            .font(.headline)
                        Text(deadlineText)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    Spacer(minLength: 6)
                }

                if record != nil {
                    Button(role: .destructive) {
                        cancelChallenge()
                    } label: {
                        Label("Annulla sfida", systemImage: "xmark.circle")
                            .font(.subheadline.weight(.semibold))
                    }
                }
            }
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        } else if isIgnored {
            ignoredCard
        } else {
            emptyCard
        }
    }

    private var header: some View {
        HStack(spacing: 14) {
            IconBadge(symbol: "flag", tint: Palette.accent, size: 50)

            VStack(alignment: .leading, spacing: 3) {
                Text("Sfida della settimana")
                    .font(.title3.bold())
                Text(record == nil ? "Proposta sulle ultime 4 settimane" : "Accettata sulle ultime 4 settimane")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Spacer(minLength: 6)
        }
    }

    private func ring(kind: WeeklyChallenge.Kind, target: Int) -> some View {
        let progress = ringProgress(kind: kind, target: target)

        return ZStack {
            Circle()
                .stroke(Palette.accent.opacity(0.15), lineWidth: 16)

            Circle()
                .trim(from: 0, to: progress)
                .stroke(Palette.accent, style: StrokeStyle(lineWidth: 16, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(.snappy, value: progress)

            VStack(spacing: 2) {
                Text("\(currentValue(kind: kind))")
                    .font(.system(size: 50, weight: .bold))
                    .foregroundStyle(Palette.accent)
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)

                Text("di \(target) \(kind.unit)")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(width: 214, height: 214)
        .frame(maxWidth: .infinity)
    }

    private func askText(kind: WeeklyChallenge.Kind, target: Int, baseline: Int) -> String {
        switch kind {
        case .minutes:
            guard baseline > 0 else { return "+\(target) minuti" }
            let percent = Int(((Double(target - baseline) / Double(baseline)) * 100).rounded())
            return percent > 0 ? "+\(percent)%" : "+\(target) minuti"
        case .sessions:
            let extra = target - baseline
            return extra == 1 ? "+1 sessione" : "+\(extra) sessioni"
        }
    }

    private func acceptButton(kind: WeeklyChallenge.Kind, target: Int, baseline: Int) -> some View {
        Button {
            accept(kind: kind, target: target, baseline: baseline)
        } label: {
            Text("Accetta")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.white)
                .padding(.horizontal, 18)
                .padding(.vertical, 10)
                .background(Palette.accent, in: Capsule())
        }
        .buttonStyle(.plain)
    }

    private var ignoreButton: some View {
        Button {
            ignoreChallenge()
        } label: {
            Text("Ignora")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.primary)
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(Palette.inset, in: Capsule())
        }
        .buttonStyle(.plain)
    }

    private var ignoredCard: some View {
        VStack(spacing: 12) {
            Image(systemName: "flag.slash")
                .font(.system(size: 42, weight: .light))
                .foregroundStyle(Palette.accent)
            Text("Sfida ignorata")
                .font(.headline)
            Text("Ne arriva una nuova lunedì, calcolata sulle prossime quattro settimane.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 30)
        .padding(.horizontal, 18)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private var emptyCard: some View {
        VStack(spacing: 12) {
            Image(systemName: "flag")
                .font(.system(size: 42, weight: .light))
                .foregroundStyle(Palette.accent)
            Text("Servono almeno due settimane")
                .font(.headline)
            Text("Completa qualche allenamento: la sfida arriva calcolata sulle tue ultime quattro settimane.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 30)
        .padding(.horizontal, 18)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private var infoCard: some View {
        HStack(alignment: .top, spacing: 12) {
            IconBadge(symbol: "doc.text", tint: Palette.blue, size: 44)

            Text("Se accetti la sfida compare qui fino a domenica e il risultato resta nello storico delle sfide.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            Spacer(minLength: 0)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    // MARK: - Storico delle sfide

    @ViewBuilder
    private var historyCard: some View {
        let past = pastRecords

        if !past.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                Text("Storico delle sfide")
                    .font(.title3.bold())

                VStack(spacing: 0) {
                    ForEach(Array(past.enumerated()), id: \.element.id) { index, challenge in
                        historyRow(challenge)

                        if index < past.count - 1 {
                            Divider()
                                .padding(.leading, 66)
                        }
                    }
                }
                .background(Palette.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            }
        }
    }

    private func historyRow(_ challenge: WeeklyChallenge) -> some View {
        let value = ChallengePlanner.result(for: challenge, sessions: sessions)
        let achieved = value >= challenge.target

        return HStack(spacing: 12) {
            IconBadge(
                symbol: achieved ? "checkmark.seal.fill" : "xmark.seal.fill",
                tint: achieved ? Palette.green : Palette.orange,
                size: 40
            )

            VStack(alignment: .leading, spacing: 2) {
                Text("Settimana del \(weekLabel(challenge.weekStart))")
                    .font(.subheadline.weight(.semibold))
                Text("\(challenge.target) \(challenge.kind.unit) · \(achieved ? "raggiunta" : "mancata")")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer(minLength: 6)

            Text("\(value)")
                .font(.title3.bold())
                .foregroundStyle(achieved ? Palette.green : Palette.orange)
                .monospacedDigit()
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
    }

    // MARK: - Azioni

    private func currentValue(kind: WeeklyChallenge.Kind) -> Int {
        guard let interval = ChallengePlanner.weekInterval(offset: 0) else { return 0 }
        return ChallengePlanner.value(kind: kind, sessions: sessions.filter { interval.contains($0.startedAt) })
    }

    private func ringProgress(kind: WeeklyChallenge.Kind, target: Int) -> Double {
        min(1, Double(currentValue(kind: kind)) / Double(max(1, target)))
    }

    private func accept(kind: WeeklyChallenge.Kind, target: Int, baseline: Int) {
        guard let start = currentStart else { return }

        let challenge = WeeklyChallenge(
            id: UUID(),
            weekStart: start,
            kind: kind,
            target: target,
            baseline: baseline
        )

        ChallengeStore.accept(challenge)

        withAnimation(.snappy) {
            records = ChallengeStore.load()
            ignoredWeekStart = ChallengeStore.ignoredWeekStart
        }
    }

    private func ignoreChallenge() {
        guard let start = currentStart else { return }

        ChallengeStore.ignoredWeekStart = start

        withAnimation(.snappy) {
            ignoredWeekStart = start
        }
    }

    private func cancelChallenge() {
        guard let record else { return }

        ChallengeStore.cancel(record)

        withAnimation(.snappy) {
            records = ChallengeStore.load()
        }
    }

    private func weekLabel(_ date: Date) -> String {
        date.formatted(.dateTime.day().month(.abbreviated))
    }
}
