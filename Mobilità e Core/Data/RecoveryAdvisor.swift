//
//  RecoveryAdvisor.swift
//  Mobilità e Core
//

import Foundation

/// Consiglio di recupero: quando il fastidio delle ultime sessioni è alto.
struct RecoveryAdvice {
    /// Media del fastidio più alto delle ultime sessioni, da 0 a 10.
    let average: Double
    /// Distretto che ha dato più fastidio.
    let district: MuscleDistrict
    /// Quante sessioni sono state guardate.
    let sessionCount: Int
    /// Scheda consigliata fra Ritorno dopo infortunio e Mobilità quotidiana.
    let workout: Workout
}

enum RecoveryAdvisor {
    /// Da questa media in su il consiglio compare.
    static let threshold: Double = 6
    /// Si guardano solo le sessioni di queste ultime giornate.
    static let windowDays = 14

    /// Consiglio di recupero, oppure nil quando il fastidio è basso o manca lo storico.
    /// Con `avoiding` le schede che caricano un distretto da proteggere perdono punti.
    static func advice(
        sessions: [WorkoutSession],
        workouts: [Workout],
        avoiding: Set<MuscleDistrict> = []
    ) -> RecoveryAdvice? {
        let calendar = Calendar.current
        guard let start = calendar.date(byAdding: .day, value: -windowDays, to: Date()) else { return nil }

        let recent = Array(
            sessions
                .filter { $0.startedAt >= start }
                .sorted { $0.startedAt > $1.startedAt }
                .prefix(3)
        )

        guard !recent.isEmpty else { return nil }

        let levels = recent.map { session in
            session.painEntries.map(\.level).max() ?? 0
        }
        let average = Double(levels.reduce(0, +)) / Double(levels.count)
        guard average >= threshold else { return nil }

        // Distretto con il fastidio più alto; a pari livello conta la volta più recente.
        var totals: [MuscleDistrict: Int] = [:]
        var latest: [MuscleDistrict: Date] = [:]

        for session in recent {
            for entry in session.painEntries where entry.level > 0 {
                totals[entry.district, default: 0] += entry.level
                if (latest[entry.district] ?? .distantPast) < session.startedAt {
                    latest[entry.district] = session.startedAt
                }
            }
        }

        guard let district = totals.keys.max(by: { first, second in
            let firstTotal = totals[first] ?? 0
            let secondTotal = totals[second] ?? 0
            if firstTotal != secondTotal { return firstTotal < secondTotal }
            return (latest[first] ?? .distantPast) < (latest[second] ?? .distantPast)
        }) else { return nil }

        // Fra le due schede leggere vince quella che lavora di più sul distretto.
        let candidates = workouts.filter { workout in
            workout.isPreset && (workout.goal == .recuperoInfortuni || workout.goal == .mobilita)
        }

        guard let workout = candidates.max(by: { first, second in
            let firstScore = score(first, district: district, avoiding: avoiding)
            let secondScore = score(second, district: district, avoiding: avoiding)
            if firstScore != secondScore { return firstScore < secondScore }
            return first.goal != .recuperoInfortuni && second.goal == .recuperoInfortuni
        }) else { return nil }

        return RecoveryAdvice(
            average: average,
            district: district,
            sessionCount: recent.count,
            workout: workout
        )
    }

    /// Più blocchi lavorano il distretto che fa male, meglio è; ogni blocco su un
    /// distretto da proteggere pesa invece contro.
    private static func score(
        _ workout: Workout,
        district: MuscleDistrict,
        avoiding: Set<MuscleDistrict>
    ) -> Int {
        let focus = workout.blocks.filter { $0.district == district }.count
        let risk = workout.blocks.filter { block in
            avoiding.contains(block.district) && block.district != district
        }.count
        return focus * 2 - risk * 3
    }
}
