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
    /// Il carico da provare, quando nello storico c'è un peso.
    var weightKg: Double? = nil
    /// I dischi per lato che danno quel carico.
    var plates: [Double] = []

    /// "circa 80 kg · 25 + 5 + 2,5 kg per lato", oppure nil senza carico.
    var loadText: String? {
        guard let weightKg, weightKg > 0 else { return nil }

        let plates = PlateCalculator.platesText(plates)
        return "circa \(BlockPlan.formattedWeight(weightKg)) kg · \(plates) per lato"
    }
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
            return advised(
                progress,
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
            return advised(
                progress,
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
            return advised(
                progress,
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
            return advised(
                progress,
                kind: .increase,
                title: "Un passo avanti",
                detail: "Target raggiunto con \(effortText): la prossima volta prova \(sets) serie da \(next) \(unit), con \(rest) secondi di recupero.",
                symbol: "arrow.up.right",
                sets: sets,
                target: next,
                rest: rest
            )
        }

        return advised(
            progress,
            kind: .hold,
            title: "Resta qui",
            detail: "\(effortText.capitalized): la prossima volta resta su \(sets) serie da \(target) \(unit); quando lo sforzo scende sotto 7, sali di \(step) \(unit).",
            symbol: "equal.circle",
            sets: sets,
            target: target,
            rest: rest
        )
    }

    /// Il carico da provare per un numero di ripetizioni, dalla stima del
    /// massimo e dai dischi del bilanciere olimpico: si arrotonda in basso a un
    /// peso che si può caricare davvero. Nil quando non c'è un carico.
    static func load(for oneMax: Double, reps: Int) -> (weightKg: Double, plates: [Double])? {
        guard oneMax > 0, reps > 0 else { return nil }

        let percent = PlateCalculator.steps
            .min { abs($0.reps - reps) < abs($1.reps - reps) }?
            .percent ?? 70
        let goal = oneMax * Double(percent) / 100
        let plates = PlateCalculator.loads(for: goal, bar: .olimpico).plates

        guard !plates.isEmpty else { return nil }

        return (PlateCalculator.total(plates, bar: .olimpico), plates)
    }

    /// Il consiglio con il carico per il target, quando lo storico ha un peso.
    private static func advised(
        _ progress: ExerciseProgress,
        kind: ProgressionKind,
        title: String,
        detail: String,
        symbol: String,
        sets: Int,
        target: Int,
        rest: Int
    ) -> ProgressionAdvice {
        let suggested = progress.oneMax.flatMap { load(for: $0, reps: target) }

        return ProgressionAdvice(
            kind: kind,
            title: title,
            detail: detail,
            symbol: symbol,
            sets: sets,
            target: target,
            rest: rest,
            weightKg: suggested?.weightKg,
            plates: suggested?.plates ?? []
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
