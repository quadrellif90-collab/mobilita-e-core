//
//  MovementScreen.swift
//  Mobilità e Core
//
//  Valutazione del movimento: cinque test, punteggio per zona e piano.
//

import Foundation

/// Un test della valutazione: cosa fare e quale zona misura.
struct MovementTest: Identifiable, Hashable {
    let id: String
    let title: String
    let instruction: String
    let symbol: String
    let district: MuscleDistrict
}

/// La valutazione del movimento: cinque prove, un punteggio da 0 a 100 e il piano.
enum MovementScreen {
    /// I cinque test, dal basso verso l'alto: gambe, anche, spalle, caviglie e core.
    static let tests: [MovementTest] = [
        MovementTest(
            id: "squat",
            title: "Squat profondo",
            instruction: "In piedi, accovacciati con i talloni a terra e le braccia in alto: resta 5 secondi senza mollare.",
            symbol: "figure.flexibility",
            district: .ginocchia
        ),
        MovementTest(
            id: "hinge",
            title: "Piegamento in avanti",
            instruction: "Gambe tese, piegati in avanti e prova a toccare le punte: la schiena resta lunga, mai inarcata.",
            symbol: "figure.walk",
            district: .schiena
        ),
        MovementTest(
            id: "spalla",
            title: "Mano dietro la schiena",
            instruction: "Un braccio in alto con la mano dietro la nuca, l'altro dal basso: prova a toccare le dita dietro la schiena.",
            symbol: "figure.arms.open",
            district: .spalle
        ),
        MovementTest(
            id: "equilibrio",
            title: "Equilibrio su una gamba",
            instruction: "In piedi su una gamba sola, braccia aperte: resta 20 secondi senza appoggiarti e senza far muovere il piede.",
            symbol: "figure.mind.and.body",
            district: .caviglie
        ),
        MovementTest(
            id: "core",
            title: "Tenuta del core",
            instruction: "Plank sui gomiti, 30 secondi: la schiena resta dritta e il bacino non scende.",
            symbol: "figure.core.training",
            district: .core
        )
    ]

    /// Le parole del punteggio, da 1 a 5.
    static func label(for rating: Int) -> String {
        switch rating {
        case 1: return "Non riesco"
        case 2: return "Con fatica"
        case 3: return "Così così"
        case 4: return "Bene"
        case 5: return "Facile"
        default: return "Da fare"
        }
    }

    /// I punteggi salvati sul dispositivo, uno per test: 0 vuol dire non fatto.
    static func scores(from stored: String) -> [Int] {
        let digits = Array(stored).compactMap { $0.wholeNumberValue }
        return tests.indices.map { index in
            index < digits.count ? min(5, max(0, digits[index])) : 0
        }
    }

    /// I punteggi come stringa da salvare, un carattere per test.
    static func stored(_ scores: [Int]) -> String {
        tests.indices.map { index in
            let value = index < scores.count ? min(5, max(0, scores[index])) : 0
            return String(value)
        }
        .joined()
    }

    /// Vero quando tutti e cinque i test hanno un punteggio.
    static func isComplete(_ scores: [Int]) -> Bool {
        tests.indices.allSatisfy { index in
            index < scores.count && scores[index] > 0
        }
    }

    /// Il punteggio da 0 a 100: quanto è facile il movimento.
    static func score(_ scores: [Int]) -> Int {
        guard isComplete(scores) else { return 0 }
        let total = scores.prefix(tests.count).reduce(0, +)
        return Int((Double(total) / Double(tests.count * 5) * 100).rounded())
    }

    /// Le due zone con il punteggio più basso, da allenare per prime.
    static func weakest(_ scores: [Int]) -> [MovementTest] {
        tests
            .enumerated()
            .filter { index, _ in index < scores.count && scores[index] > 0 }
            .sorted { scores[$0.offset] < scores[$1.offset] }
            .prefix(2)
            .map { $0.element }
    }

    /// Il consiglio per le prossime quattro settimane.
    static func advice(_ scores: [Int]) -> String {
        let weak = weakest(scores)
        guard !weak.isEmpty else {
            return "Completa i cinque test per avere il piano delle prossime quattro settimane."
        }

        let zones = weak
            .map { $0.district.title.lowercased() }
            .joined(separator: " e ")

        return "Per le prossime quattro settimane lavora prima su \(zones): due sedute a settimana bastano, dieci minuti a seduta. Poi rifai i test e guarda se il punteggio sale."
    }

    /// Quando è stata fatta l'ultima valutazione, se c'è.
    static func date(from interval: Double) -> Date? {
        interval > 0 ? Date(timeIntervalSince1970: interval) : nil
    }

    /// Vero quando l'ultima valutazione è vecchia di quattro settimane.
    static func needsRetest(_ interval: Double) -> Bool {
        guard let date = date(from: interval) else { return true }
        return Date().timeIntervalSince(date) > 28 * 24 * 3600
    }

    /// Il riepilogo da condividere, con il punteggio e le zone.
    static func summary(_ scores: [Int]) -> String {
        guard isComplete(scores) else {
            return "Valutazione del movimento non completata."
        }

        let zones = tests
            .enumerated()
            .map { index, test in "\(test.district.title): \(scores[index]) di 5" }
            .joined(separator: ", ")

        return "Valutazione del movimento: \(score(scores)) su 100 (\(zones))."
    }
}
