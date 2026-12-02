//
//  BreathingView.swift
//  Mobilità e Core
//

import SwiftData
import SwiftUI
import UIKit

struct BreathingView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    @AppStorage("breathingPattern") private var patternRaw = BreathingPattern.Kind.box.rawValue
    @AppStorage("breathingMinutes") private var minutes = 3
    @AppStorage("breathingVibration") private var vibration = true

    @State private var runPattern: BreathingPattern?
    @State private var showRun = false

    private var pattern: BreathingPattern {
        BreathingPattern.pattern(for: BreathingPattern.Kind(rawValue: patternRaw) ?? .box)
    }

    private var firstPhase: BreathingPhase {
        pattern.phases[0]
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    previewCard
                    patternsCard
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 24)
            }
            .background(Palette.background)
            .navigationTitle("Respiro guidato")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Menu {
                        ForEach([2, 3, 5], id: \.self) { value in
                            Button(value == 1 ? "1 minuto" : "\(value) minuti") { minutes = value }
                        }
                    } label: {
                        HStack(spacing: 5) {
                            Text("\(minutes) minuti")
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
                        dismiss()
                    } label: {
                        Text("Annulla")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 6)
                            .background(Palette.accent, in: Capsule())
                    }
                }
            }
            .safeAreaInset(edge: .bottom) { bottomBar }
            .fullScreenCover(isPresented: $showRun) {
                if let runPattern {
                    BreathingRunView(
                        pattern: runPattern,
                        minutes: minutes,
                        vibration: vibration,
                        onFinish: { duration, cycles in
                            save(duration: duration, cycles: cycles, pattern: runPattern)
                        }
                    )
                }
            }
        }
    }

    // MARK: - Anteprima

    private var previewCard: some View {
        VStack(spacing: 16) {
            ZStack {
                Circle()
                    .stroke(Palette.accent.opacity(0.25), lineWidth: 4)

                VStack(spacing: 2) {
                    Text(firstPhase.name)
                        .font(.system(size: 34, weight: .bold))

                    Text("\(firstPhase.seconds)")
                        .font(.system(size: 64, weight: .bold, design: .rounded))
                        .foregroundStyle(Palette.accent)
                }
            }
            .frame(width: 250, height: 250)

            Text("\(pattern.title) · \(pattern.subtitle)")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 24)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    // MARK: - Schemi

    private var patternsCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Schema")
                .font(.title3.bold())

            VStack(spacing: 0) {
                ForEach(Array(BreathingPattern.all.enumerated()), id: \.element.id) { index, item in
                    patternRow(item)

                    if index < BreathingPattern.all.count - 1 {
                        Divider()
                            .padding(.leading, 58)
                    }
                }
            }
            .padding(.horizontal, 14)
            .background(Palette.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
    }

    private func patternRow(_ item: BreathingPattern) -> some View {
        let selected = item.kind == pattern.kind

        return Button {
            withAnimation(.snappy) {
                patternRaw = item.kind.rawValue
            }
        } label: {
            HStack(spacing: 14) {
                IconBadge(symbol: item.symbol, tint: tint(for: item.kind), size: 44)

                VStack(alignment: .leading, spacing: 2) {
                    Text(item.title)
                        .font(.headline)
                        .foregroundStyle(.primary)
                    Text(item.subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer(minLength: 6)

                Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(selected ? Palette.accent : Color.secondary.opacity(0.35))
            }
            .padding(.vertical, 12)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func tint(for kind: BreathingPattern.Kind) -> Color {
        switch kind {
        case .box: return Palette.teal
        case .relax: return Palette.green
        case .coherence: return Palette.blue
        }
    }

    // MARK: - Avvio

    private var bottomBar: some View {
        HStack(spacing: 14) {
            Button {
                vibration.toggle()
            } label: {
                VStack(alignment: .leading, spacing: 2) {
                    Label("Vibrazione", systemImage: vibration ? "iphone.radiowaves.left.and.right" : "iphone.slash")
                        .font(.subheadline)
                        .foregroundStyle(.primary)
                    Text(vibration ? "Attivata" : "Disattivata")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
            .buttonStyle(.plain)

            Divider()
                .frame(height: 30)

            VStack(alignment: .leading, spacing: 2) {
                Label("Schermo acceso", systemImage: "sun.max")
                    .font(.subheadline)
                    .foregroundStyle(.primary)
                Text("Attivato")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }

            Spacer(minLength: 4)

            Button {
                runPattern = pattern
                showRun = true
            } label: {
                Text("Avvia respiro")
                    .font(.headline)
                    .padding(.horizontal, 2)
                    .padding(.vertical, 4)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .buttonBorderShape(.capsule)
            .tint(Palette.accent)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
        .padding(.horizontal, 20)
        .padding(.bottom, 8)
        .background(Palette.background)
    }

    // MARK: - Salvataggio

    private func save(duration: Int, cycles: Int, pattern: BreathingPattern) {
        guard duration >= 10, cycles > 0 else { return }

        let endedAt = Date()
        let session = WorkoutSession(
            workoutID: UUID(),
            workoutTitle: "Respiro",
            goal: .recuperoInfortuni,
            startedAt: endedAt.addingTimeInterval(-Double(duration)),
            endedAt: endedAt,
            durationSeconds: duration,
            completedSets: cycles,
            completedReps: 0,
            skippedSteps: 0,
            entries: [
                ExerciseLog(
                    exerciseID: "breathing-\(pattern.kind.rawValue)",
                    name: "Respiro \(pattern.title)",
                    symbol: pattern.symbol,
                    sets: cycles,
                    reps: 0,
                    seconds: duration
                )
            ],
            note: "\(pattern.title) · \(pattern.subtitle)"
        )

        modelContext.insert(session)
        try? modelContext.save()

        Task {
            await HealthStore.shared.saveMindfulSession(
                startedAt: session.startedAt,
                endedAt: session.endedAt
            )
        }
    }
}

// MARK: - Sessione guidata

struct BreathingRunView: View {
    @Environment(\.dismiss) private var dismiss

    let pattern: BreathingPattern
    let minutes: Int
    let vibration: Bool
    let onFinish: (_ duration: Int, _ cycles: Int) -> Void

    @State private var session: BreathingSession?
    @State private var circleScale: CGFloat = 0.62
    @State private var didFinish = false

    var body: some View {
        ZStack {
            Palette.background.ignoresSafeArea()

            VStack(spacing: 22) {
                HStack {
                    Button {
                        finishEarly()
                    } label: {
                        Text("Termina")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Palette.accent)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 6)
                            .background(Palette.accent.opacity(0.12), in: Capsule())
                    }

                    Spacer()

                    Text("\(minutes) minuti")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.secondary)
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)

                Spacer()

                ZStack {
                    Circle()
                        .stroke(Palette.accent.opacity(0.18), lineWidth: 4)

                    Circle()
                        .fill(Palette.accent.opacity(0.10))
                        .scaleEffect(circleScale)

                    VStack(spacing: 2) {
                        Text(session?.phase.name ?? "")
                            .font(.system(size: 30, weight: .bold))

                        Text("\(session?.phaseSeconds ?? 0)")
                            .font(.system(size: 60, weight: .bold, design: .rounded))
                            .foregroundStyle(Palette.accent)
                    }
                }
                .frame(width: 300, height: 300)

                Text("\(pattern.title) · \(pattern.subtitle)")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)

                Text("Giri completati: \(session?.cycles ?? 0)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()

                Spacer()

                Text("\(remainingText) rimanenti")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.secondary)
                    .padding(.bottom, 20)
            }
        }
        .onAppear {
            UIApplication.shared.isIdleTimerDisabled = true
            start()
        }
        .onDisappear {
            UIApplication.shared.isIdleTimerDisabled = false
            session?.stop()
        }
        .onChange(of: session?.phaseIndex) { _, _ in
            animateCircle()
        }
        .onChange(of: session?.isFinished) { _, finished in
            if finished == true {
                complete()
            }
        }
    }

    private var remainingText: String {
        (session?.remainingSeconds ?? 0).clockString
    }

    private func start() {
        guard session == nil else { return }

        let newSession = BreathingSession(pattern: pattern, minutes: minutes, vibration: vibration)
        session = newSession
        newSession.start()

        let first = pattern.phases[0]
        if first.name == "Inspira" {
            withAnimation(.easeInOut(duration: Double(first.seconds))) {
                circleScale = 1
            }
        }
    }

    private func animateCircle() {
        guard let session else { return }

        let phase = session.phase
        let target: CGFloat?

        if phase.name == "Inspira" {
            target = 1
        } else if phase.name == "Espira" {
            target = 0.62
        } else {
            target = nil
        }

        guard let target else { return }

        withAnimation(.easeInOut(duration: Double(phase.seconds))) {
            circleScale = target
        }
    }

    private func finishEarly() {
        session?.finish()
    }

    private func complete() {
        guard let session, !didFinish else { return }
        didFinish = true
        onFinish(session.durationSeconds, session.cycles)
        dismiss()
    }
}
