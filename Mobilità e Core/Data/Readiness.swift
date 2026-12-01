//
//  Readiness.swift
//  Mobilità e Core
//

import Foundation

/// Quanto è carica la settimana rispetto al mese.
enum LoadLevel {
    case basso, nellaMedia, alto

    var title: String {
        switch self {
        case .basso: return "Carico basso"
        case .nellaMedia: return "Carico nella media"
        case .alto: return "Carico alto"
        }
    }
}

struct TrainingLoadInfo {
    /// Minuti delle ultime sette giornate di storico.
    let acuteMinutes: Int
    /// Media dei minuti a settimana delle ultime quattro settimane.
    let chronicMinutes: Int
    let ratio: Double

    var level: LoadLevel {
        if ratio > 1.3 { return .alto }
        if ratio < 0.7 { return .basso }
        return .nellaMedia
    }

    /// "1,25".
    var ratioText: String {
        guard ratio > 0 else { return "—" }
        return String(format: "%.2f", ratio).replacingOccurrences(of: ".", with: ",")
    }
}

/// Lo stato di recupero e la seduta che conviene fare adesso.
struct ReadinessAdvice {
    /// Da 0 a 100.
    let score: Int
    let load: TrainingLoadInfo
    let title: String
    let explanation: String
    /// Obiettivo della scheda consigliata.
    let goal: TrainingGoal
    let usesHealth: Bool
}

enum ReadinessPlanner {
    static func advice(sessions: [WorkoutSession], health: HealthMetrics, now: Date = Date()) -> ReadinessAdvice {
        let calendar = Calendar.current
        let startOfWeek = calendar.date(byAdding: .day, value: -7, to: now) ?? now
        let startOfMonth = calendar.date(byAdding: .day, value: -28, to: now) ?? now

        let acute = sessions
            .filter { $0.startedAt >= startOfWeek }
            .reduce(0) { $0 + $1.durationSeconds } / 60
        let monthTotal = sessions
            .filter { $0.startedAt >= startOfMonth }
            .reduce(0) { $0 + $1.durationSeconds } / 60
        let chronic = monthTotal / 4
        let ratio = chronic > 0
            ? Double(acute) / Double(chronic)
            : (acute > 0 ? 1.5 : 0)

        let load = TrainingLoadInfo(acuteMinutes: acute, chronicMinutes: chronic, ratio: ratio)

        var score = 70.0
        var notes: [String] = []

        if let sleep = health.sleepHours {
            if sleep >= 7 {
                score += 6
            } else if sleep < 6 {
                score -= 12
            }
            notes.append("sonno \(ReadinessPlanner.hoursText(sleep))")
        }

        if let hrv = health.hrv {
            if hrv >= 50 {
                score += 6
            } else if hrv < 30 {
                score -= 8
            }
            notes.append("variabilità \(Int(hrv.rounded())) ms")
        }

        if let resting = health.restingHeartRate {
            if resting <= 55 {
                score += 4
            } else if resting >= 70 {
                score -= 6
            }
            notes.append("battito a riposo \(Int(resting.rounded()))")
        }

        switch load.level {
        case .alto:
            score -= 18
        case .basso:
            score += 6
        case .nellaMedia:
            break
        }

        let finalScore = Int(min(100, max(0, score.rounded())))

        let title: String
        let advice: String
        let goal: TrainingGoal

        if finalScore < 45 {
            title = "Oggi meglio recuperare"
            advice = "Il corpo chiede una seduta leggera: articolazioni libere, respiro e stretching, senza cercare il carico."
            goal = .recuperoInfortuni
        } else if finalScore < 70 {
            title = "Una seduta normale"
            advice = "Puoi allenarti senza forzare: mobilità e stabilità con le serie complete, ascoltando come rispondi."
            goal = .mobilita
        } else {
            title = "Puoi spingere"
            advice = "Recupero e carico sono in equilibrio: puoi fare la seduta piena, anche con una serie in più."
            goal = .core
        }

        var parts: [String] = []
        if !notes.isEmpty {
            parts.append("Dati di oggi: \(notes.joined(separator: ", ")).")
        }
        parts.append("Ultimi 7 giorni \(acute) min, media \(chronic) min a settimana.")
        parts.append(advice)

        return ReadinessAdvice(
            score: finalScore,
            load: load,
            title: title,
            explanation: parts.joined(separator: " "),
            goal: goal,
            usesHealth: health.hasData
        )
    }

    /// "7,4".
    static func hoursText(_ value: Double) -> String {
        String(format: "%.1f", value).replacingOccurrences(of: ".", with: ",")
    }
}
