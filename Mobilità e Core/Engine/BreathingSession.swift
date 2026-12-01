//
//  BreathingSession.swift
//  Mobilità e Core
//

import Foundation
import Observation

struct BreathingPhase: Hashable {
    let name: String
    let seconds: Int
}

struct BreathingPattern: Identifiable, Hashable {
    enum Kind: String, CaseIterable, Identifiable {
        case box, relax, coherence

        var id: String { rawValue }
    }

    let kind: Kind
    let phases: [BreathingPhase]

    var id: String { kind.rawValue }

    var title: String {
        switch kind {
        case .box: return "4 - 4 - 4 - 4"
        case .relax: return "4 - 7 - 8"
        case .coherence: return "6 - 6"
        }
    }

    var subtitle: String {
        switch kind {
        case .box: return "Box"
        case .relax: return "Rilassamento"
        case .coherence: return "Coerenza"
        }
    }

    var symbol: String {
        switch kind {
        case .box: return "lungs.fill"
        case .relax: return "leaf.fill"
        case .coherence: return "figure.pool.swim"
        }
    }

    static func pattern(for kind: Kind) -> BreathingPattern {
        switch kind {
        case .box:
            return BreathingPattern(
                kind: .box,
                phases: [
                    BreathingPhase(name: "Inspira", seconds: 4),
                    BreathingPhase(name: "Trattieni", seconds: 4),
                    BreathingPhase(name: "Espira", seconds: 4),
                    BreathingPhase(name: "Trattieni", seconds: 4)
                ]
            )
        case .relax:
            return BreathingPattern(
                kind: .relax,
                phases: [
                    BreathingPhase(name: "Inspira", seconds: 4),
                    BreathingPhase(name: "Trattieni", seconds: 7),
                    BreathingPhase(name: "Espira", seconds: 8)
                ]
            )
        case .coherence:
            return BreathingPattern(
                kind: .coherence,
                phases: [
                    BreathingPhase(name: "Inspira", seconds: 6),
                    BreathingPhase(name: "Espira", seconds: 6)
                ]
            )
        }
    }

    static var all: [BreathingPattern] {
        Kind.allCases.map { pattern(for: $0) }
    }
}

/// Respiro guidato: fasi che si alternano con una vibrazione leggera a ogni cambio.
@Observable
final class BreathingSession {
    let pattern: BreathingPattern
    let totalSeconds: Int
    let vibrationEnabled: Bool

    private(set) var startedAt = Date()
    private(set) var finishedAt: Date?
    private(set) var remaining: Double
    private(set) var phaseIndex = 0
    private(set) var phaseRemaining: Double
    private(set) var cycles = 0
    private(set) var isPaused = false
    private(set) var isFinished = false

    private var timer: Timer?
    private var lastTick: Date?

    init(pattern: BreathingPattern, minutes: Int, vibration: Bool) {
        self.pattern = pattern
        self.totalSeconds = max(1, minutes) * 60
        self.vibrationEnabled = vibration
        self.remaining = Double(max(1, minutes) * 60)
        self.phaseRemaining = Double(pattern.phases[0].seconds)
    }

    var phase: BreathingPhase {
        pattern.phases[phaseIndex % pattern.phases.count]
    }

    var phaseSeconds: Int {
        max(0, Int(ceil(phaseRemaining)))
    }

    var remainingSeconds: Int {
        max(0, Int(ceil(remaining)))
    }

    var durationSeconds: Int {
        max(0, totalSeconds - remainingSeconds)
    }

    var progress: Double {
        min(1, max(0, 1 - remaining / Double(max(1, totalSeconds))))
    }

    func start() {
        guard timer == nil else { return }
        startedAt = Date()
        lastTick = Date()

        let timer = Timer(timeInterval: 0.2, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.tick()
            }
        }
        timer.tolerance = 0.05
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    func stop() {
        timer?.invalidate()
        timer = nil
    }

    func finish() {
        guard !isFinished else { return }
        isFinished = true
        finishedAt = Date()
        stop()
    }

    private func tick() {
        guard !isFinished, !isPaused else {
            lastTick = Date()
            return
        }

        let now = Date()
        let delta = max(0, min(now.timeIntervalSince(lastTick ?? now), 1))
        lastTick = now

        remaining = max(0, remaining - delta)
        phaseRemaining = max(0, phaseRemaining - delta)

        if phaseRemaining <= 0 {
            advancePhase()
        }

        if remaining <= 0 {
            finish()
        }
    }

    private func advancePhase() {
        phaseIndex += 1

        if phaseIndex % pattern.phases.count == 0 {
            cycles += 1
        }

        phaseRemaining = Double(pattern.phases[phaseIndex % pattern.phases.count].seconds)

        if vibrationEnabled {
            Feedback.impact(.soft)
        }
    }
}
