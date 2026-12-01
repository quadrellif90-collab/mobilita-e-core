//
//  EquipmentStats.swift
//  Mobilità e Core
//

import Foundation

/// Il tempo passato con un attrezzo e l'ultima volta che è stato usato.
struct EquipmentStat: Identifiable {
    let equipment: Equipment
    let seconds: Int
    let lastUsed: Date

    var id: String { equipment.rawValue }
}

/// Il riepilogo per attrezzo: tempo, uso più recente e miglior peso con i manubri.
struct EquipmentSummary {
    let stats: [EquipmentStat]
    let bestWeightKg: Double?
    let bestWeightDate: Date?

    var isEmpty: Bool { stats.isEmpty }
}

enum EquipmentStats {
    /// Tempo per ogni attrezzo usato nelle serie, letto dalle sessioni.
    /// A pari tempo vince l'attrezzo usato più di recente.
    static func summary(from sessions: [WorkoutSession], now: Date = Date()) -> EquipmentSummary {
        var seconds: [Equipment: Int] = [:]
        var lastUsed: [Equipment: Date] = [:]
        var bestWeight: Double = 0
        var bestDate: Date?

        let calendar = Calendar.current
        let threeMonthsAgo = calendar.date(byAdding: .month, value: -3, to: now) ?? now

        for session in sessions {
            for entry in session.entries {
                let perSet = entry.sets > 0 ? entry.seconds / entry.sets : entry.seconds

                for log in entry.setLogs {
                    seconds[log.equipment, default: 0] += max(0, perSet)

                    if (lastUsed[log.equipment] ?? .distantPast) < session.startedAt {
                        lastUsed[log.equipment] = session.startedAt
                    }

                    guard session.startedAt >= threeMonthsAgo, log.equipment.usesWeight else { continue }
                    guard log.weightKg > bestWeight else { continue }

                    bestWeight = log.weightKg
                    bestDate = session.startedAt
                }
            }
        }

        let stats = seconds.map { equipment, value in
            EquipmentStat(
                equipment: equipment,
                seconds: value,
                lastUsed: lastUsed[equipment] ?? .distantPast
            )
        }
        .sorted { first, second in
            if first.seconds != second.seconds { return first.seconds > second.seconds }
            return first.lastUsed > second.lastUsed
        }

        return EquipmentSummary(
            stats: stats,
            bestWeightKg: bestWeight > 0 ? bestWeight : nil,
            bestWeightDate: bestDate
        )
    }
}
