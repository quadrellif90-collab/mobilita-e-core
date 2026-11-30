//
//  PlayerView.swift
//  Mobilità e Core
//

import SwiftData
import SwiftUI
import UIKit

struct PlayerView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(\.scenePhase) private var scenePhase

    @Query(sort: \Exercise.name) private var exercises: [Exercise]

    @State private var player: WorkoutPlayer
    @State private var showExitDialog = false
    @State private var didSave = false

    init(workout: Workout) {
        _player = State(initialValue: WorkoutPlayer(workout: workout))
    }

    var body: some View {
        ZStack {
            Palette.background.ignoresSafeArea()

            if player.isFinished {
                SessionSummaryView(player: player) {
                    dismiss()
                }
            } else {
                session
            }
        }
        .interactiveDismissDisabled()
        .onAppear {
            UIApplication.shared.isIdleTimerDisabled = true
            player.start()
        }
        .onDisappear {
            UIApplication.shared.isIdleTimerDisabled = false
            player.stop()
        }
        .onChange(of: player.isFinished) { _, finished in
            if finished {
                saveSession()
            }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase != .active {
                player.pause()
            }
        }
        .confirmationDialog("Terminare la sessione?", isPresented: $showExitDialog, titleVisibility: .visible) {
            Button("Termina e salva") {
                player.finish()
                saveSession()
                dismiss()
            }
            Button("Esci senza salvare", role: .destructive) {
                dismiss()
            }
            Button("Continua", role: .cancel) { }
        } message: {
            Text("La sessione verrà registrata fino a questo punto.")
        }
    }

    // MARK: - Sessione

    private var session: some View {
        VStack(spacing: 0) {
            topBar

            ScrollView {
                VStack(spacing: 16) {
                    phaseChip

                    if let exercise = mediaExercise, exercise.hasMedia {
                        ExerciseMediaView(exercise: exercise, height: 150, showsBadge: false)
                    }

                    ring
                    stepText
                    nextText
                }
                .padding(.horizontal, 24)
                .padding(.top, 6)
                .padding(.bottom, 14)
                .frame(maxWidth: .infinity)
            }
            .scrollBounceBehavior(.basedOnSize)

            controls
                .padding(.horizontal, 24)
                .padding(.bottom, 12)
        }
    }

    private var topBar: some View {
        VStack(spacing: 10) {
            HStack(spacing: 14) {
                Button {
                    showExitDialog = true
                } label: {
                    Image(systemName: "xmark")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(.secondary)
                        .frame(width: 38, height: 38)
                        .background(Color.primary.opacity(0.06), in: Circle())
                }

                Spacer()

                VStack(spacing: 2) {
                    Text(player.title)
                        .font(.footnote.weight(.semibold))
                        .lineLimit(1)
                    Text("\(player.remainingSessionSeconds.clockString) rimanenti")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }

                Spacer()

                Image(systemName: player.goal.symbol)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(player.goal.tint)
                    .frame(width: 38, height: 38)
                    .background(player.goal.tint.opacity(0.12), in: Circle())
            }

            ProgressView(value: player.overallProgress)
                .tint(player.goal.tint)
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
        .padding(.bottom, 4)
    }

    private var phaseChip: some View {
        Text(phaseLabel)
            .font(.caption.weight(.bold))
            .kerning(1.4)
            .foregroundStyle(accent)
            .padding(.horizontal, 14)
            .padding(.vertical, 7)
            .background(accent.opacity(0.12), in: Capsule())
    }

    private var ring: some View {
        ZStack {
            Circle()
                .stroke(Color.primary.opacity(0.07), lineWidth: 22)
            Circle()
                .trim(from: 0, to: ringProgress)
                .stroke(accent, style: StrokeStyle(lineWidth: 22, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(.linear(duration: 0.2), value: ringProgress)

            VStack(spacing: 5) {
                Text(primaryText)
                    .font(.system(size: 50, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .contentTransition(.numericText())
                Text(ringCaption)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
            }
        }
        .frame(width: 218, height: 218)
        .opacity(player.isPaused ? 0.4 : 1)
        .overlay {
            if player.isPaused {
                Label("In pausa", systemImage: "pause.fill")
                    .font(.footnote.weight(.semibold))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .background(.regularMaterial, in: Capsule())
            }
        }
        .animation(.easeInOut(duration: 0.2), value: player.isPaused)
    }

    private var stepText: some View {
        VStack(spacing: 8) {
            Text(stepTitle)
                .font(.title2.bold())
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .minimumScaleFactor(0.8)

            Text(stepSubtitle)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            if let step = player.currentStep, step.kind == .work, step.equipment != .corpoLibero {
                let gear = step.equipment.usesWeight && step.weightKg > 0
                    ? "\(step.equipment.shortTitle) · \(BlockPlan.formattedWeight(step.weightKg)) kg"
                    : step.equipment.shortTitle
                Label(gear, systemImage: step.equipment.symbol)
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(accent)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(accent.opacity(0.12), in: Capsule())
            }

            if let step = player.currentStep, step.kind == .work, step.totalSets > 1 {
                HStack(spacing: 6) {
                    ForEach(1...step.totalSets, id: \.self) { number in
                        Capsule()
                            .fill(number <= step.setIndex ? accent : Color.primary.opacity(0.12))
                            .frame(width: number == step.setIndex ? 24 : 10, height: 6)
                    }
                }
                .padding(.top, 2)
            }
        }
    }

    @ViewBuilder
    private var nextText: some View {
        if let step = player.currentStep, let next = step.nextName, step.kind == .work {
            HStack(spacing: 6) {
                Image(systemName: "arrow.right")
                Text("Poi: \(next)")
            }
            .font(.footnote)
            .foregroundStyle(.secondary)
        }
    }

    private var controls: some View {
        VStack(spacing: 10) {
            if let step = player.currentStep, step.kind == .work, step.mode == .reps {
                Button {
                    player.completeCurrentSet()
                } label: {
                    Text("Serie completata")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .buttonBorderShape(.capsule)
                .tint(accent)

                HStack(spacing: 10) {
                    secondaryButton(player.isPaused ? "Riprendi" : "Pausa", icon: player.isPaused ? "play.fill" : "pause.fill") {
                        player.togglePause()
                    }
                    secondaryButton("Salta", icon: "forward.fill") {
                        player.skipCurrentStep()
                    }
                }
            } else {
                Button {
                    player.togglePause()
                } label: {
                    Label(player.isPaused ? "Riprendi" : "Pausa", systemImage: player.isPaused ? "play.fill" : "pause.fill")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .buttonBorderShape(.capsule)
                .tint(accent)

                secondaryButton("Salta", icon: "forward.fill") {
                    player.skipCurrentStep()
                }
            }
        }
    }

    private func secondaryButton(_ title: String, icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: icon)
                .font(.subheadline.weight(.semibold))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 4)
        }
        .buttonStyle(.bordered)
        .controlSize(.large)
        .buttonBorderShape(.capsule)
        .tint(.secondary)
    }

    private func saveSession() {
        guard !didSave else { return }
        didSave = true
        modelContext.insert(player.makeSession())
        try? modelContext.save()
    }

    // MARK: - Valori derivati

    private var mediaExercise: Exercise? {
        guard let step = player.currentStep else { return nil }
        let identifier = step.kind == .rest ? (step.nextExerciseID ?? step.exerciseID) : step.exerciseID
        return exercises.first { $0.uid == identifier }
    }

    private var accent: Color {
        guard let step = player.currentStep else { return player.goal.tint }
        switch step.kind {
        case .countdown: return Palette.orange
        case .rest: return Palette.amber
        case .work: return step.phase.color
        }
    }

    private var phaseLabel: String {
        guard let step = player.currentStep else { return "" }
        switch step.kind {
        case .countdown: return "PREPARATI"
        case .rest: return "RECUPERO"
        case .work: return step.phase.title.uppercased()
        }
    }

    private var primaryText: String {
        guard let step = player.currentStep else { return "0:00" }
        if step.kind == .countdown {
            return String(max(0, Int(ceil(player.remaining))))
        }
        if step.isCountUp {
            return Int(player.elapsed.rounded()).clockString
        }
        return Int(ceil(player.remaining)).clockString
    }

    private var ringCaption: String {
        guard let step = player.currentStep else { return "" }
        if step.kind == .countdown { return "secondi" }
        if step.kind == .rest { return "riposo" }
        return step.mode == .reps ? "tempo" : "secondi"
    }

    private var stepTitle: String {
        guard let step = player.currentStep else { return "" }
        switch step.kind {
        case .countdown: return "Preparati"
        case .rest: return "Recupera"
        case .work: return step.name
        }
    }

    private var stepSubtitle: String {
        guard let step = player.currentStep else { return "" }
        switch step.kind {
        case .countdown:
            return step.name
        case .rest:
            if let next = step.nextName {
                return "Prossimo: \(next)"
            }
            return "Respira"
        case .work:
            if step.mode == .reps {
                return "\(step.targetReps) ripetizioni · serie \(step.setIndex) di \(step.totalSets)"
            }
            return "Serie \(step.setIndex) di \(step.totalSets)"
        }
    }

    private var ringProgress: Double {
        guard let step = player.currentStep else { return 0 }
        if step.isCountUp {
            return min(1, player.elapsed / max(15, Double(step.targetReps) * 3))
        }
        let total = Double(max(1, step.duration))
        return min(1, max(0, 1 - player.remaining / total))
    }
}

// MARK: - Riepilogo

struct SessionSummaryView: View {
    let player: WorkoutPlayer
    let onClose: () -> Void

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                VStack(spacing: 10) {
                    Image(systemName: "checkmark.seal.fill")
                        .font(.system(size: 52))
                        .foregroundStyle(Palette.accent)
                    Text("Sessione completata")
                        .font(.title2.bold())
                    Text(player.title)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .padding(.top, 30)

                HStack(spacing: 10) {
                    StatTile(value: player.durationText, label: "durata")
                    StatTile(value: "\(player.stats.completedSets)", label: "serie")
                }
                HStack(spacing: 10) {
                    StatTile(value: "\(player.stats.completedReps)", label: "ripetizioni")
                    StatTile(value: "\(player.stats.entries.count)", label: "esercizi")
                }

                if !player.stats.entries.isEmpty {
                    VStack(spacing: 0) {
                        ForEach(Array(player.stats.entries.enumerated()), id: \.element.id) { index, entry in
                            HStack(spacing: 12) {
                                IconBadge(symbol: entry.symbol, size: 34)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(entry.name)
                                        .font(.subheadline.weight(.semibold))
                                    Text(entry.detailText)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                    if !entry.equipmentSummary.isEmpty {
                                        Text("Attrezzi: \(entry.equipmentSummary)")
                                            .font(.caption2)
                                            .foregroundStyle(.secondary)
                                    }
                                }
                                Spacer()
                            }
                            .padding(.vertical, 10)

                            if index < player.stats.entries.count - 1 {
                                Divider()
                                    .padding(.leading, 46)
                            }
                        }
                    }
                    .padding(.horizontal, 14)
                    .background(Palette.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                }

                Text("La sessione è nello storico con serie, ripetizioni e durata.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            .padding(.horizontal, 22)
            .padding(.bottom, 24)
        }
        .background(Palette.background)
        .safeAreaInset(edge: .bottom) {
            Button {
                onClose()
            } label: {
                Text("Chiudi")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .buttonBorderShape(.capsule)
            .tint(Palette.accent)
            .padding(.horizontal, 22)
            .padding(.bottom, 8)
            .padding(.top, 6)
            .background(.bar)
        }
    }
}
