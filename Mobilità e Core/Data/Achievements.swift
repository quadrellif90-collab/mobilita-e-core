//
//  Achievements.swift
//  Mobilità e Core
//
//  I traguardi: cosa hai raggiunto nella storia dell'app e a che punto sei.
//

import Foundation

/// Un traguardo: il nome, il motivo e quanto manca.
struct Achievement: Identifiable {
    let id: String
    let title: String
    let detail: String
    let symbol: String
    let isUnlocked: Bool
    let progress: String
}

enum Achievements {
    static func all(sessions: [WorkoutSession]) -> [Achievement] {
        let totalMinutes = sessions.reduce(0) { $0 + $1.durationSeconds } / 60
        let totalSets = sessions.reduce(0) { $0 + $1.completedSets }
        let bestStreak = Consistency.bestStreak(sessions: sessions)
        let goals = Set(sessions.map { $0.goal })

        return [
            make(
                id: "prima",
                title: "La prima volta",
                detail: "Una sessione in storico.",
                symbol: "flag.checkered",
                value: sessions.count,
                target: 1,
                unit: "sessioni"
            ),
            make(
                id: "dieci",
                title: "Dieci sessioni",
                detail: "La costanza comincia qui.",
                symbol: "10.circle",
                value: sessions.count,
                target: 10,
                unit: "sessioni"
            ),
            make(
                id: "cinquanta",
                title: "Cinquanta sessioni",
                detail: "Un'abitudine vera.",
                symbol: "50.circle",
                value: sessions.count,
                target: 50,
                unit: "sessioni"
            ),
            make(
                id: "ora",
                title: "Un'ora in tutto",
                detail: "Sessanta minuti di lavoro.",
                symbol: "clock",
                value: totalMinutes,
                target: 60,
                unit: "minuti"
            ),
            make(
                id: "dieci-ore",
                title: "Dieci ore in tutto",
                detail: "Seicento minuti di lavoro.",
                symbol: "clock.badge.checkmark",
                value: totalMinutes,
                target: 600,
                unit: "minuti"
            ),
            make(
                id: "serie",
                title: "Cento serie",
                detail: "Cento serie completate.",
                symbol: "square.stack.3d.up",
                value: totalSets,
                target: 100,
                unit: "serie"
            ),
            make(
                id: "streak3",
                title: "Tre giorni di fila",
                detail: "Tre giorni senza saltare.",
                symbol: "flame",
                value: bestStreak,
                target: 3,
                unit: "giorni"
            ),
            make(
                id: "streak7",
                title: "Sette giorni di fila",
                detail: "Una settimana intera.",
                symbol: "flame.fill",
                value: bestStreak,
                target: 7,
                unit: "giorni"
            ),
            make(
                id: "streak30",
                title: "Trenta giorni di fila",
                detail: "Un mese senza saltare.",
                symbol: "calendar.badge.checkmark",
                value: bestStreak,
                target: 30,
                unit: "giorni"
            ),
            make(
                id: "obiettivi",
                title: "Ogni obiettivo",
                detail: "Almeno una sessione per ognuno dei sette obiettivi.",
                symbol: "circle.grid.3x3.fill",
                value: goals.count,
                target: TrainingGoal.allCases.count,
                unit: "obiettivi"
            )
        ]
    }

    /// Quanti traguardi sono stati raggiunti.
    static func unlockedCount(sessions: [WorkoutSession]) -> Int {
        all(sessions: sessions).filter(\.isUnlocked).count
    }

    private static func make(
        id: String,
        title: String,
        detail: String,
        symbol: String,
        value: Int,
        target: Int,
        unit: String
    ) -> Achievement {
        Achievement(
            id: id,
            title: title,
            detail: detail,
            symbol: symbol,
            isUnlocked: value >= target,
            progress: value >= target ? "raggiunto" : "\(value) di \(target) \(unit)"
        )
    }
}
