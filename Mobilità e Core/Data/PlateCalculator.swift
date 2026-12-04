//
//  PlateCalculator.swift
//  Mobilità e Core
//
//  I dischi sul bilanciere e la stima del massimo per una ripetizione.
//

import Foundation

/// Il bilanciere che hai: olimpico, tecnico, EZ oppure nessuno.
enum BarType: String, Codable, CaseIterable, Identifiable, Hashable {
    case olimpico, tecnico, ez, nessuno

    var id: String { rawValue }

    var title: String {
        switch self {
        case .olimpico: return "Olimpico"
        case .tecnico: return "Tecnico"
        case .ez: return "EZ"
        case .nessuno: return "Senza bilanciere"
        }
    }

    var kg: Double {
        switch self {
        case .olimpico: return 20
        case .tecnico: return 15
        case .ez: return 10
        case .nessuno: return 0
        }
    }
}

/// Una percentuale del massimo con le ripetizioni che ci stanno.
struct PercentageStep: Identifiable {
    let percent: Int
    let reps: Int

    var id: Int { percent }
}

/// Il calcolo dei dischi, fatto sul telefono con regole esplicite.
enum PlateCalculator {
    /// I dischi che si trovano in palestra, dal più grande al più piccolo.
    static let plates: [Double] = [25, 20, 15, 10, 5, 2.5, 1.25, 0.5]

    /// Quante coppie di ogni disco si contano per lato: due dei grandi, una
    /// dei piccoli.
    private static func limit(for plate: Double) -> Int {
        plate >= 5 ? 2 : 1
    }

    /// I dischi da mettere per lato per arrivare al peso: quando il peso non
    /// si raggiunge, `leftover` dice quanti chili restano fuori.
    static func loads(
        for target: Double,
        bar: BarType = .olimpico,
        available: Set<Double>? = nil
    ) -> (plates: [Double], leftover: Double) {
        let barKg = bar.kg
        let inventory = available ?? Set(plates)

        guard target >= barKg else {
            return ([], barKg - target)
        }

        let perSide = (target - barKg) / 2
        var remaining = perSide
        var picked: [Double] = []

        for plate in plates.sorted(by: >) where inventory.contains(plate) {
            var used = 0

            while used < limit(for: plate), remaining >= plate - 0.001 {
                picked.append(plate)
                remaining -= plate
                used += 1
            }
        }

        return (picked, max(0, remaining * 2))
    }

    /// Il peso totale con i dischi scelti e il bilanciere.
    static func total(_ plates: [Double], bar: BarType = .olimpico) -> Double {
        bar.kg + plates.reduce(0, +) * 2
    }

    /// "20 + 10 + 2,5 kg" oppure "Nessun disco".
    static func platesText(_ plates: [Double]) -> String {
        guard !plates.isEmpty else { return "Nessun disco" }

        return plates.map { BlockPlan.formattedWeight($0) }.joined(separator: " + ") + " kg"
    }

    /// La stima del massimo per una ripetizione (Epley):
    /// peso × (1 + ripetizioni / 30), arrotondata al mezzo chilo.
    /// Le ripetizioni in riserva contano come ripetizioni possibili.
    static func oneMax(weight: Double, reps: Int, rir: Int = 0) -> Double {
        guard weight > 0, reps > 0 else { return 0 }

        let estimation = weight * (1 + Double(reps + max(0, rir)) / 30)
        return (estimation * 2).rounded() / 2
    }

    /// Le percentuali del massimo con le ripetizioni che ci stanno.
    static let steps: [PercentageStep] = [
        PercentageStep(percent: 100, reps: 1),
        PercentageStep(percent: 95, reps: 2),
        PercentageStep(percent: 90, reps: 3),
        PercentageStep(percent: 85, reps: 5),
        PercentageStep(percent: 80, reps: 6),
        PercentageStep(percent: 75, reps: 8),
        PercentageStep(percent: 70, reps: 10),
        PercentageStep(percent: 65, reps: 12),
        PercentageStep(percent: 60, reps: 15)
    ]

    /// "116,5 kg" per il massimo stimato.
    static func oneMaxText(_ value: Double) -> String {
        "\(BlockPlan.formattedWeight(value)) kg"
    }
}
