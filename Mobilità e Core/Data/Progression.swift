//
//  Progression.swift
//  Mobilità e Core
//
//  Il consiglio per la prossima volta, calcolato dallo storico e dallo sforzo.
//

import Foundation

/// Di che tipo è il consiglio: salire, restare o tornare indietro.
enum ProgressionKind {
    case increase, hold, reduce
}

/// Il consiglio per la prossima volta che fai un esercizio.
struct ProgressionAdvice {
    let kind: ProgressionKind
    let title: String
    let detail: String
    let symbol: String
    /// Le serie da fare la prossima volta.
    let sets: Int
    /// Il target: ripetizioni oppure secondi, secondo la modalità.
    let target: Int
    /// Il recupero fra le serie, in secondi.
    let rest: Int
}

/// Le regole del consiglio: nessuna AI e nessun server, solo storico e sforzo.
enum ProgressionPlanner {
    static func advice(
        for exercise: Exercise,
        progress: ExerciseProgress,
        effort: Int?
    ) -> ProgressionAdvice? {
        guard let last = progress.attempts.last, last.value > 0 else { return nil }

        let target = progress.isDuration ? exercise.defaultSeconds : exercise.defaultReps
        let unit = progress.isDuration ? "secondi" : "ripetizioni"
        let step = progress.isDuration ? 5 : 2
        let sets = max(1, last.sets)
        let rest = max(5, exercise.defaultRest)
        let effortText = effort.map { "sforzo \($0) di 10" } ?? "sforzo non segnato"

        // Sotto il target: prima si arriva in fondo, poi si sale.
        if last.value < target {
            return ProgressionAdvice(
                kind: .reduce,
                title: "Resta sul target",
                detail: "L'ultima volta \(last.value) \(unit) su \(target): la prossima volta fai \(sets) serie da \(target) \(unit) e non salire finché non arrivi in fondo senza fatica.",
                symbol: "arrow.down.right",
                sets: sets,
                target: target,
                rest: rest
            )
        }

        // Sforzo alto: prima il recupero.
        if let effort, effort >= 9 {
            return ProgressionAdvice(
                kind: .hold,
                title: "Prima il recupero",
                detail: "\(effortText.capitalized): la prossima volta resta su \(sets) serie da \(target) \(unit) e allunga il recupero a \(rest + 15) secondi.",
                symbol: "pause.circle",
                sets: sets,
                target: target,
                rest: rest + 15
            )
        }

        let recent = progress.attempts.suffix(2)
        let steady = recent.count == 2 && recent.allSatisfy { $0.value >= target }
        let comfortable = effort.map { $0 <= 7 } ?? false

        // Due volte sopra il target e sforzo basso: si sale di un passo.
        if steady, comfortable {
            let next = last.value + step
            return ProgressionAdvice(
                kind: .increase,
                title: "Prova \(next) \(unit)",
                detail: "Due volte sopra il target con \(effortText): la prossima volta \(sets) serie da \(next) \(unit), con \(rest) secondi di recupero.",
                symbol: "arrow.up.right",
                sets: sets,
                target: next,
                rest: rest
            )
        }

        // Target raggiunto con sforzo basso: un passo avanti.
        if comfortable {
            let next = target + step
            return ProgressionAdvice(
                kind: .increase,
                title: "Un passo avanti",
                detail: "Target raggiunto con \(effortText): la prossima volta prova \(sets) serie da \(next) \(unit), con \(rest) secondi di recupero.",
                symbol: "arrow.up.right",
                sets: sets,
                target: next,
                rest: rest
            )
        }

        return ProgressionAdvice(
            kind: .hold,
            title: "Resta qui",
            detail: "\(effortText.capitalized): la prossima volta resta su \(sets) serie da \(target) \(unit); quando lo sforzo scende sotto 7, sali di \(step) \(unit).",
            symbol: "equal.circle",
            sets: sets,
            target: target,
            rest: rest
        )
    }

    /// Scrive il consiglio in un blocco: serie, ripetizioni o secondi, recupero.
    static func apply(_ advice: ProgressionAdvice, to block: BlockPlan) -> BlockPlan {
        var updated = block
        updated.sets = max(1, advice.sets)
        updated.restSeconds = max(0, advice.rest)

        if updated.mode == .reps {
            updated.reps = max(1, advice.target)
        } else {
            updated.workSeconds = max(5, advice.target)
        }

        return updated
    }
}
