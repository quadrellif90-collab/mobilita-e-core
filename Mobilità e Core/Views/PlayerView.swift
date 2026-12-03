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
    @State private var savedSession: WorkoutSession?

    init(workout: Workout, isDeload: Bool = false) {
        _player = State(initialValue: WorkoutPlayer(workout: workout, deload: isDeload))
    }

    init(checkpoint: SessionCheckpoint) {
        _player = State(initialValue: WorkoutPlayer(checkpoint: checkpoint))
    }

    var body: some View {
        ZStack {
            Palette.background.ignoresSafeArea()

            if player.isFinished {
                SessionSummaryView(player: player) { note, effort, district, pain in
                    closeSummary(note: note, effort: effort, district: district, pain: pain)
                }
            } else {
                session
            }
        }
        .interactiveDismissDisabled()
        .onAppear {
            UIApplication.shared.isIdleTimerDisabled = true
            player.start()
            startLiveActivity()
        }
        .task {
            // I pulsanti della Live Activity lasciano un comando qui: si legge
            // ogni quarto di secondo, senza aprire un'altra schermata.
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(300))
                guard !player.isFinished else { return }
                guard let command = TodayWidgetStore.takeCommand() else { continue }

                switch command {
                case "togglePause":
                    player.togglePause()
                case "skipStep":
                    player.skipCurrentStep()
                case "longerRest":
                    player.extend(by: 15)
                default:
                    break
                }
            }
        }
        .onDisappear {
            UIApplication.shared.isIdleTimerDisabled = false
            player.stop()
            PlayerLiveActivity.end()
        }
        .onChange(of: player.isFinished) { _, finished in
            if finished {
                saveSession()
                PlayerLiveActivity.end()
            }
        }
        .onChange(of: player.currentStep?.id) { _, _ in
            refreshLiveActivity()
            saveCheckpoint()
        }
        .onChange(of: player.isPaused) { _, _ in
            refreshLiveActivity()
        }
        .onChange(of: scenePhase) { _, phase in
            if phase != .active {
                player.pause()
                saveCheckpoint()
            }
        }
        .confirmationDialog("Terminare la sessione?", isPresented: $showExitDialog, titleVisibility: .visible) {
            Button("Termina e salva") {
                player.finish()
                saveSession()
                dismiss()
            }
            Button("Esci senza salvare", role: .destructive) {
                SessionCheckpointStore.clear()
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

                    if let exercise = mediaExercise {
                        if exercise.hasMedia {
                            ExerciseMediaView(exercise: exercise, height: 150, showsBadge: false)
                        } else if let videoID = exercise.youtubeID {
                            YouTubePlayerView(videoID: videoID, autoplay: true)
                                .frame(height: 170)
                                .frame(maxWidth: .infinity)
                                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                                .id(exercise.uid)
                        } else if exercise.hasVideo {
                            ExerciseVideoView(exercise: exercise, height: 170, autoplay: true)
                                .id(exercise.uid)
                        }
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

            if player.isDeload {
                HStack(spacing: 6) {
                    Image(systemName: "battery.25percent")
                        .font(.caption2.weight(.bold))
                    Text("Scarico · \(player.reducedSets) serie in meno")
                        .font(.caption2.weight(.semibold))
                        .monospacedDigit()
                }
                .foregroundStyle(Palette.accent)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(Palette.accent.opacity(0.12), in: Capsule())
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
        guard savedSession == nil else { return }

        let session = player.makeSession()
        modelContext.insert(session)
        savedSession = session
        try? modelContext.save()
        SessionCheckpointStore.clear()

        Task { await HealthStore.shared.save(session) }
    }

    /// Salva il punto di ripresa a ogni passo: se iOS chiude l'app, la sessione
    /// si ritrova invece di sparire.
    private func saveCheckpoint() {
        guard let checkpoint = player.checkpoint() else { return }
        SessionCheckpointStore.save(checkpoint)
    }

    /// Chiude il riepilogo salvando la nota, la valutazione e il distretto scelti.
    private func closeSummary(note: String, effort: Int, district: MuscleDistrict?, pain: [PainEntry]) {
        saveSession()

        if let session = savedSession {
            session.note = note.trimmingCharacters(in: .whitespacesAndNewlines)
            session.effort = min(10, max(0, effort))
            session.focusDistrictRaw = district?.rawValue ?? ""
            session.painEntries = pain.filter { $0.level > 0 }
            try? modelContext.save()
        }

        dismiss()
    }

    // MARK: - Attività in corso

    /// Porta la sessione nella schermata di blocco e nella Dynamic Island.
    private func startLiveActivity() {
        guard let step = player.currentStep else { return }
        PlayerLiveActivity.start(state: liveState(for: step), startedAt: player.startedAt)
    }

    private func refreshLiveActivity() {
        guard !player.isFinished, let step = player.currentStep else { return }
        PlayerLiveActivity.update(liveState(for: step))
    }

    private func liveState(for step: PlanStep) -> PlayerActivityAttributes.ContentState {
        let now = Date()
        let remaining = max(0, Int(player.remaining.rounded()))

        return PlayerActivityAttributes.ContentState(
            workoutTitle: player.title,
            title: stepTitle,
            phaseLabel: phaseLabel,
            setLabel: liveSetLabel(for: step),
            nextName: step.nextName ?? "",
            isPaused: player.isPaused,
            isDeload: player.isDeload,
            countsDown: !step.isCountUp,
            phaseStart: now,
            phaseEnd: now.addingTimeInterval(TimeInterval(max(1, remaining))),
            remaining: remaining,
            elapsed: max(0, Int(player.elapsed.rounded()))
        )
    }

    private func liveSetLabel(for step: PlanStep) -> String {
        switch step.kind {
        case .countdown:
            return step.name
        case .rest:
            return "Recupero"
        case .work:
            if step.totalRounds > 1 {
                return "Giro \(step.roundIndex) di \(step.totalRounds)"
            }
            return step.mode == .reps
                ? "\(step.targetReps) ripetizioni · serie \(step.setIndex) di \(step.totalSets)"
                : "Serie \(step.setIndex) di \(step.totalSets)"
        }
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

        if step.totalRounds > 1 {
            return "GIRO \(step.roundIndex) DI \(step.totalRounds)"
        }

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
    let onClose: (_ note: String, _ effort: Int, _ district: MuscleDistrict?, _ pain: [PainEntry]) -> Void

    @State private var note = ""
    @State private var effort = 0
    @State private var district: MuscleDistrict?
    @State private var pain: [PainEntry] = []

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

                feedbackCard
                painCard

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
                onClose(note, effort, district, pain)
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

    // MARK: - Note e sensazioni

    private var feedbackCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 10) {
                Image(systemName: "square.and.pencil")
                    .font(.subheadline)
                    .foregroundStyle(Palette.accent)
                Text("Come è andata?")
                    .font(.headline)
                Spacer()
                Text("facoltativo")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }

            TextField("Scrivi come è andata", text: $note, axis: .vertical)
                .font(.subheadline)
                .lineLimit(2...5)
                .padding(12)
                .background(Palette.inset, in: RoundedRectangle(cornerRadius: 14, style: .continuous))

            VStack(alignment: .leading, spacing: 9) {
                HStack {
                    Text("Sforzo percepito")
                        .font(.subheadline.weight(.semibold))
                    Spacer()
                    Text(effort == 0 ? "nessuna valutazione" : "\(effort) di 10")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }

                HStack(spacing: 5) {
                    ForEach(1...10, id: \.self) { value in
                        Button {
                            effort = effort == value ? 0 : value
                        } label: {
                            Text("\(value)")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(effort >= value ? Color.white : Color.primary)
                                .monospacedDigit()
                                .frame(maxWidth: .infinity)
                                .frame(height: 32)
                                .background(
                                    effort >= value ? Palette.accent : Palette.inset,
                                    in: RoundedRectangle(cornerRadius: 8, style: .continuous)
                                )
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Sforzo \(value) di 10")
                    }
                }
            }

            districtPicker
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .padding(.top, 2)
    }

    private var painCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                Image(systemName: "bandage")
                    .font(.subheadline)
                    .foregroundStyle(Palette.rose)
                Text("Diario del dolore")
                    .font(.headline)
                Spacer()
                Text("facoltativo")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }

            Text("Se hai sentito fastidio, segna quanto da 0 a 10.")
                .font(.caption)
                .foregroundStyle(.secondary)

            PainEntryEditor(entries: $pain)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private var districtPicker: some View {
        Menu {
            Button("Nessun distretto") { district = nil }
            Divider()
            ForEach(MuscleDistrict.allCases) { item in
                Button(item.title) { district = item }
            }
        } label: {
            VStack(alignment: .leading, spacing: 10) {
                Text("Distretto che ha lavorato di più")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)

                HStack(spacing: 6) {
                    Text(district?.title ?? "Nessuno")
                        .font(.subheadline.weight(.semibold))
                    Image(systemName: "chevron.down")
                        .font(.caption2.weight(.bold))
                }
                .foregroundStyle(Palette.accent)
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(Palette.accent.opacity(0.12), in: Capsule())
            }
        }
    }
}
