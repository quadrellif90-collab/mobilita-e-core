//
//  WorkoutPlayer.swift
//  Mobilità e Core
//

import Foundation
import Observation

// MARK: - Passo del player

struct PlanStep: Identifiable, Hashable {
    enum Kind: String, Hashable {
        case countdown, work, rest
    }

    var id: UUID
    var kind: Kind
    var phase: Phase
    var exerciseID: String
    var name: String
    var symbol: String
    var district: MuscleDistrict
    var setIndex: Int
    var totalSets: Int
    var mode: ExerciseMode
    var targetReps: Int
    var duration: Int
    var equipment: Equipment
    var weightKg: Double
    var nextName: String?
    var nextExerciseID: String?
    var roundIndex: Int = 1
    var totalRounds: Int = 1

    var isCountUp: Bool { kind == .work && mode == .reps }
}

enum PlanBuilder {
    /// Trasforma i blocchi della scheda nella sequenza esatta di passi del player.
    static func steps(
        for blocks: [BlockPlan],
        countdown: Int,
        circuitRounds: Int = 0,
        circuitRest: Int = 0
    ) -> [PlanStep] {
        guard circuitRounds >= 2, !blocks.isEmpty else {
            return classicSteps(for: blocks, countdown: countdown)
        }

        return circuitSteps(
            for: blocks,
            countdown: countdown,
            rounds: min(6, max(2, circuitRounds)),
            rest: circuitRest
        )
    }

    /// Un giro di circuito: tutti gli esercizi di seguito, una serie ciascuno,
    /// poi il recupero tra i giri.
    private static func circuitSteps(for blocks: [BlockPlan], countdown: Int, rounds: Int, rest: Int) -> [PlanStep] {
        var steps: [PlanStep] = []
        let first = blocks[0]

        for round in 1...rounds {
            steps.append(
                PlanStep(
                    id: UUID(),
                    kind: .countdown,
                    phase: first.phase,
                    exerciseID: first.exerciseID,
                    name: first.name,
                    symbol: first.symbol,
                    district: first.district,
                    setIndex: 1,
                    totalSets: 1,
                    mode: first.mode,
                    targetReps: first.reps,
                    duration: max(3, countdown),
                    equipment: first.equipment,
                    weightKg: first.weightKg,
                    nextName: first.name,
                    nextExerciseID: first.exerciseID,
                    roundIndex: round,
                    totalRounds: rounds
                )
            )

            for (index, block) in blocks.enumerated() {
                let next: BlockPlan?
                if index + 1 < blocks.count {
                    next = blocks[index + 1]
                } else if round < rounds {
                    next = first
                } else {
                    next = nil
                }

                steps.append(
                    PlanStep(
                        id: UUID(),
                        kind: .work,
                        phase: block.phase,
                        exerciseID: block.exerciseID,
                        name: block.name,
                        symbol: block.symbol,
                        district: block.district,
                        setIndex: 1,
                        totalSets: 1,
                        mode: block.mode,
                        targetReps: block.reps,
                        duration: block.mode == .durata ? max(5, block.workSeconds) : 0,
                        equipment: block.equipment,
                        weightKg: block.weightKg,
                        nextName: next?.name,
                        nextExerciseID: next?.exerciseID,
                        roundIndex: round,
                        totalRounds: rounds
                    )
                )
            }

            if round < rounds, rest > 0 {
                steps.append(
                    PlanStep(
                        id: UUID(),
                        kind: .rest,
                        phase: first.phase,
                        exerciseID: first.exerciseID,
                        name: "Recupero tra i giri",
                        symbol: "arrow.triangle.2.circlepath",
                        district: first.district,
                        setIndex: 1,
                        totalSets: 1,
                        mode: first.mode,
                        targetReps: first.reps,
                        duration: rest,
                        equipment: first.equipment,
                        weightKg: first.weightKg,
                        nextName: "Giro \(round + 1) di \(rounds)",
                        nextExerciseID: first.exerciseID,
                        roundIndex: round,
                        totalRounds: rounds
                    )
                )
            }
        }

        return steps
    }

    private static func classicSteps(for blocks: [BlockPlan], countdown: Int) -> [PlanStep] {
        var steps: [PlanStep] = []

        for (offset, block) in blocks.enumerated() {
            let sets = max(1, block.sets)
            let rest = max(5, block.restSeconds)
            let nextName = offset + 1 < blocks.count ? blocks[offset + 1].name : nil
            let nextID = offset + 1 < blocks.count ? blocks[offset + 1].exerciseID : nil

            steps.append(
                PlanStep(
                    id: UUID(),
                    kind: .countdown,
                    phase: block.phase,
                    exerciseID: block.exerciseID,
                    name: block.name,
                    symbol: block.symbol,
                    district: block.district,
                    setIndex: 1,
                    totalSets: sets,
                    mode: block.mode,
                    targetReps: block.reps,
                    duration: max(3, countdown),
                    equipment: block.equipment,
                    weightKg: block.weightKg,
                    nextName: block.name,
                    nextExerciseID: block.exerciseID
                )
            )

            for setIndex in 1...sets {
                steps.append(
                    PlanStep(
                        id: UUID(),
                        kind: .work,
                        phase: block.phase,
                        exerciseID: block.exerciseID,
                        name: block.name,
                        symbol: block.symbol,
                        district: block.district,
                        setIndex: setIndex,
                        totalSets: sets,
                        mode: block.mode,
                        targetReps: block.reps,
                        duration: block.mode == .durata ? max(5, block.workSeconds) : 0,
                        equipment: block.equipment,
                        weightKg: block.weightKg,
                        nextName: setIndex < sets ? nil : nextName,
                        nextExerciseID: setIndex < sets ? nil : nextID
                    )
                )

                if setIndex < sets {
                    steps.append(restStep(block: block, duration: rest, setIndex: setIndex, nextName: block.name, nextID: block.exerciseID))
                } else if let nextName {
                    steps.append(restStep(block: block, duration: rest, setIndex: setIndex, nextName: nextName, nextID: nextID))
                }
            }
        }

        return steps
    }

    private static func restStep(block: BlockPlan, duration: Int, setIndex: Int, nextName: String, nextID: String?) -> PlanStep {
        PlanStep(
            id: UUID(),
            kind: .rest,
            phase: block.phase,
            exerciseID: block.exerciseID,
            name: block.name,
            symbol: block.symbol,
            district: block.district,
            setIndex: setIndex,
            totalSets: max(1, block.sets),
            mode: block.mode,
            targetReps: block.reps,
            duration: duration,
            equipment: block.equipment,
            weightKg: block.weightKg,
            nextName: nextName,
            nextExerciseID: nextID
        )
    }
}

// MARK: - Statistiche

struct SessionStats: Codable {
    var workSeconds: Int = 0
    var completedSets: Int = 0
    var completedReps: Int = 0
    var skippedSteps: Int = 0
    private(set) var entries: [ExerciseLog] = []

    mutating func add(_ step: PlanStep, sets: Int, reps: Int, seconds: Int) {
        let setLog = SetLog(equipment: step.equipment, weightKg: step.weightKg)
        if let index = entries.firstIndex(where: { $0.exerciseID == step.exerciseID }) {
            entries[index].sets += sets
            entries[index].reps += reps
            entries[index].seconds += seconds
            entries[index].setLogs.append(contentsOf: repeatElement(setLog, count: sets))
        } else {
            entries.append(
                ExerciseLog(
                    exerciseID: step.exerciseID,
                    name: step.name,
                    symbol: step.symbol,
                    sets: sets,
                    reps: reps,
                    seconds: seconds,
                    setLogs: Array(repeatElement(setLog, count: sets))
                )
            )
        }
    }
}

// MARK: - Player

@Observable
final class WorkoutPlayer {
    let workoutID: UUID
    let title: String
    let goal: TrainingGoal
    let soundEnabled: Bool
    let hapticsEnabled: Bool
    /// Vero quando la voce dice esercizio, serie e recuperi.
    let voiceEnabled: Bool
    /// Vero quando la sessione è la versione alleggerita della settimana di scarico.
    let isDeload: Bool
    /// Quante serie sono state tolte rispetto alla scheda intera.
    let reducedSets: Int
    /// I blocchi di partenza, per il punto di ripresa.
    let sourceBlocks: [BlockPlan]
    /// I giri del circuito e il recupero fra i giri, per il punto di ripresa.
    let circuitRounds: Int
    let circuitRest: Int

    private(set) var steps: [PlanStep] = []
    private(set) var index: Int = 0
    private(set) var remaining: Double = 0
    private(set) var elapsed: Double = 0
    private(set) var isPaused: Bool = false
    private(set) var isFinished: Bool = false
    private(set) var startedAt: Date = Date()
    private(set) var finishedAt: Date?
    private(set) var stats = SessionStats()

    private var timer: Timer?
    private var lastTick: Date?
    private var didStart = false
    /// Vero quando la sessione riprende da un punto salvato.
    private var restored = false

    init(
        workoutID: UUID,
        title: String,
        goal: TrainingGoal,
        blocks: [BlockPlan],
        countdown: Int,
        sound: Bool,
        haptics: Bool,
        circuitRounds: Int = 0,
        circuitRest: Int = 0,
        deload: Bool = false,
        voice: Bool = false
    ) {
        let prepared: [BlockPlan]

        if deload {
            prepared = blocks.map { block in
                var light = block
                light.sets = Swift.max(1, block.sets - 1)
                return light
            }
        } else {
            prepared = blocks
        }

        self.workoutID = workoutID
        self.title = title
        self.goal = goal
        self.soundEnabled = sound
        self.hapticsEnabled = haptics
        self.voiceEnabled = voice
        self.isDeload = deload
        self.reducedSets = deload
            ? blocks.reduce(0) { $0 + $1.sets } - prepared.reduce(0) { $0 + $1.sets }
            : 0
        self.sourceBlocks = blocks
        self.circuitRounds = circuitRounds
        self.circuitRest = circuitRest
        self.steps = PlanBuilder.steps(
            for: prepared,
            countdown: countdown,
            circuitRounds: circuitRounds,
            circuitRest: circuitRest
        )
        prepareCurrentStep(playFeedback: false)
    }

    convenience init(workout: Workout, deload: Bool = false) {
        let defaults = UserDefaults.standard
        let countdown = defaults.object(forKey: "playerCountdown") as? Int ?? 5
        let sound = defaults.object(forKey: "playerSound") as? Bool ?? true
        let haptics = defaults.object(forKey: "playerHaptics") as? Bool ?? true
        let voice = defaults.object(forKey: "playerVoice") as? Bool ?? false
        self.init(
            workoutID: workout.uid,
            title: workout.title,
            goal: workout.goal,
            blocks: workout.blocks,
            countdown: countdown,
            sound: sound,
            haptics: haptics,
            circuitRounds: workout.isCircuit ? workout.rounds : 0,
            circuitRest: workout.roundRestSeconds,
            deload: deload,
            voice: voice
        )
    }

    /// Riprende una sessione dal suo punto salvato.
    convenience init(checkpoint: SessionCheckpoint) {
        let defaults = UserDefaults.standard
        let countdown = defaults.object(forKey: "playerCountdown") as? Int ?? 5
        let sound = defaults.object(forKey: "playerSound") as? Bool ?? true
        let haptics = defaults.object(forKey: "playerHaptics") as? Bool ?? true
        let voice = defaults.object(forKey: "playerVoice") as? Bool ?? false

        self.init(
            workoutID: checkpoint.workoutID,
            title: checkpoint.title,
            goal: checkpoint.goal,
            blocks: checkpoint.blocks,
            countdown: countdown,
            sound: sound,
            haptics: haptics,
            circuitRounds: checkpoint.circuitRounds,
            circuitRest: checkpoint.circuitRest,
            deload: checkpoint.isDeload,
            voice: voice
        )

        restore(
            index: checkpoint.stepIndex,
            elapsedSeconds: checkpoint.elapsedSeconds,
            stats: checkpoint.stats
        )
    }

    // MARK: Stato derivato

    var currentStep: PlanStep? {
        steps.indices.contains(index) ? steps[index] : nil
    }

    var overallProgress: Double {
        guard !steps.isEmpty else { return 0 }
        return min(1, Double(index) / Double(steps.count))
    }

    var durationSeconds: Int {
        Int((finishedAt ?? Date()).timeIntervalSince(startedAt))
    }

    var durationText: String {
        durationSeconds.clockString
    }

    /// Tempo stimato che manca alla fine della sessione.
    var remainingSessionSeconds: Int {
        guard !steps.isEmpty else { return 0 }
        var total = 0.0
        if let step = currentStep {
            if step.isCountUp {
                total += max(0, Double(step.targetReps) * 3 - elapsed)
            } else {
                total += max(0, remaining)
            }
        }
        let start = min(index + 1, steps.count)
        if start < steps.count {
            for position in start..<steps.count {
                let step = steps[position]
                total += step.isCountUp ? Double(step.targetReps) * 3 : Double(step.duration)
            }
        }
        return Int(total.rounded())
    }

    // MARK: Controllo

    func start() {
        guard !didStart else { return }
        didStart = true
        if !restored {
            startedAt = Date()
        }
        lastTick = Date()
        scheduleTimer()
        prepareCurrentStep(playFeedback: !restored)
    }

    func togglePause() {
        guard !isFinished else { return }
        isPaused.toggle()
        lastTick = Date()
        if isPaused, hapticsEnabled {
            Feedback.impact(.light)
        }
    }

    func pause() {
        guard !isFinished, !isPaused else { return }
        isPaused = true
        lastTick = Date()
    }

    /// Chiude la serie corrente (usato dagli esercizi a ripetizioni).
    func completeCurrentSet() {
        guard let step = currentStep, step.kind == .work else { return }
        record(step)
        goToNextStep()
    }

    func skipCurrentStep() {
        guard !isFinished else { return }
        stats.skippedSteps += 1
        goToNextStep()
    }

    /// Allunga il passo in corso di qualche secondo: serve al recupero, dal
    /// pulsante «+15 s» della Live Activity.
    func extend(by seconds: Int) {
        guard !isFinished, !isPaused, let step = currentStep else { return }
        guard step.kind != .countdown, !step.isCountUp else { return }

        remaining = max(0, remaining) + Double(max(0, seconds))
    }

    func finish() {
        guard !isFinished else { return }
        isFinished = true
        finishedAt = Date()
        stopTimer()
        Feedback.finish(sound: soundEnabled)
        VoiceCoach.shared.say("Sessione completata.", enabled: voiceEnabled)
        if hapticsEnabled {
            Feedback.success()
        }
    }

    func stop() {
        stopTimer()
        VoiceCoach.shared.stop()
    }

    func makeSession() -> WorkoutSession {
        WorkoutSession(
            workoutID: workoutID,
            workoutTitle: title,
            goal: goal,
            startedAt: startedAt,
            endedAt: finishedAt ?? Date(),
            durationSeconds: durationSeconds,
            completedSets: stats.completedSets,
            completedReps: stats.completedReps,
            skippedSteps: stats.skippedSteps,
            entries: stats.entries
        )
    }

    // MARK: Ripresa

    /// Riporta il player al passo salvato: statistiche, tempo già fatto e pausa,
    /// così la sessione non conta il tempo con l'app chiusa.
    func restore(index savedIndex: Int, elapsedSeconds: Int, stats savedStats: SessionStats) {
        guard steps.indices.contains(savedIndex) else { return }

        index = savedIndex
        stats = savedStats
        startedAt = Date().addingTimeInterval(-Double(max(0, elapsedSeconds)))
        restored = true
        isPaused = true
        prepareCurrentStep(playFeedback: false)
    }

    /// Il punto di ripresa da salvare, quando la sessione è a metà.
    func checkpoint() -> SessionCheckpoint? {
        guard index > 0, !isFinished else { return nil }

        return SessionCheckpoint(
            workoutID: workoutID,
            title: title,
            goalRaw: goal.rawValue,
            circuitRounds: circuitRounds,
            circuitRest: circuitRest,
            isDeload: isDeload,
            blocks: sourceBlocks,
            stepIndex: index,
            elapsedSeconds: durationSeconds,
            stats: stats,
            savedAt: Date()
        )
    }

    // MARK: Motore

    private func scheduleTimer() {
        stopTimer()
        let timer = Timer(timeInterval: 0.2, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.tick()
            }
        }
        timer.tolerance = 0.05
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    private func stopTimer() {
        timer?.invalidate()
        timer = nil
    }

    private func tick() {
        guard !isPaused, !isFinished, let step = currentStep else {
            lastTick = Date()
            return
        }

        let now = Date()
        let delta = max(0, min(now.timeIntervalSince(lastTick ?? now), 1))
        lastTick = now

        if step.isCountUp {
            elapsed += delta
            return
        }

        let before = remaining
        remaining = max(0, remaining - delta)

        let beforeCeiling = Int(ceil(before))
        let afterCeiling = Int(ceil(remaining))
        if beforeCeiling != afterCeiling, afterCeiling > 0, afterCeiling <= 3 {
            Feedback.tick(sound: soundEnabled)
            if hapticsEnabled {
                Feedback.impact(.light)
            }
        }

        if remaining <= 0 {
            if step.kind == .work {
                record(step)
            }
            goToNextStep()
        }
    }

    private func goToNextStep() {
        if index + 1 >= steps.count {
            finish()
            return
        }
        index += 1
        prepareCurrentStep(playFeedback: true)
    }

    private func prepareCurrentStep(playFeedback: Bool) {
        guard let step = currentStep else { return }
        elapsed = 0
        remaining = step.isCountUp ? 0 : Double(step.duration)
        lastTick = Date()

        guard playFeedback else { return }

        switch step.kind {
        case .countdown:
            if hapticsEnabled { Feedback.impact(.light) }
        case .rest:
            Feedback.rest(sound: soundEnabled)
            if hapticsEnabled { Feedback.impact(.light) }
        case .work:
            Feedback.go(sound: soundEnabled)
            if hapticsEnabled { Feedback.impact(.medium) }
        }

        announce(step)
    }

    /// Dice esercizio, serie, target e recupero quando la voce è accesa.
    private func announce(_ step: PlanStep) {
        guard voiceEnabled else { return }

        switch step.kind {
        case .countdown:
            VoiceCoach.shared.say("Preparati. \(step.name)", enabled: true)

        case .rest:
            if let next = step.nextName {
                VoiceCoach.shared.say("Recupero. Poi \(next)", enabled: true)
            } else {
                VoiceCoach.shared.say("Recupero \(step.duration) secondi", enabled: true)
            }

        case .work:
            let target = step.mode == .reps
                ? "\(step.targetReps) ripetizioni"
                : "\(step.duration) secondi"
            VoiceCoach.shared.say(
                "\(step.name). Serie \(step.setIndex) di \(step.totalSets). \(target)",
                enabled: true
            )
        }
    }

    private func record(_ step: PlanStep) {
        stats.completedSets += 1
        if step.mode == .reps {
            let worked = max(1, Int(elapsed.rounded()))
            stats.completedReps += step.targetReps
            stats.workSeconds += worked
            stats.add(step, sets: 1, reps: step.targetReps, seconds: worked)
        } else {
            let seconds = step.duration - Int(remaining.rounded())
            let worked = max(1, min(step.duration, seconds <= 0 ? step.duration : seconds))
            stats.workSeconds += worked
            stats.add(step, sets: 1, reps: 0, seconds: worked)
        }
    }
}
