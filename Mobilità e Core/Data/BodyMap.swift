//
//  BodyMap.swift
//  Mobilità e Core
//
//  La mappa del corpo: le zone dei distretti su una figura, davanti e dietro.
//

import Foundation

/// Una parte della figura: un rettangolo o un cerchio in coordinate 0...1.
struct BodyPart {
    let isRound: Bool
    let x: Double
    let y: Double
    let width: Double
    let height: Double
}

/// Una zona della figura: le parti davanti e quelle dietro.
struct BodyZone: Identifiable {
    let district: MuscleDistrict
    let front: [BodyPart]
    let back: [BodyPart]

    var id: String { district.rawValue }
}

/// I dati della mappa: le zone sulla figura, i minuti e il fastidio per distretto.
enum BodyMap {
    /// Le zone che stanno sulla figura, nell'ordine dall'alto verso il basso.
    static let zones: [BodyZone] = [
        BodyZone(
            district: .collo,
            front: [BodyPart(isRound: false, x: 0.5, y: 0.125, width: 0.07, height: 0.045)],
            back: [BodyPart(isRound: false, x: 0.5, y: 0.125, width: 0.07, height: 0.045)]
        ),
        BodyZone(
            district: .spalle,
            front: [
                BodyPart(isRound: true, x: 0.30, y: 0.175, width: 0.10, height: 0.05),
                BodyPart(isRound: true, x: 0.70, y: 0.175, width: 0.10, height: 0.05)
            ],
            back: [
                BodyPart(isRound: true, x: 0.30, y: 0.175, width: 0.10, height: 0.05),
                BodyPart(isRound: true, x: 0.70, y: 0.175, width: 0.10, height: 0.05)
            ]
        ),
        BodyZone(
            district: .scapole,
            front: [],
            back: [
                BodyPart(isRound: true, x: 0.42, y: 0.205, width: 0.09, height: 0.05),
                BodyPart(isRound: true, x: 0.58, y: 0.205, width: 0.09, height: 0.05)
            ]
        ),
        BodyZone(
            district: .colonna,
            front: [],
            back: [BodyPart(isRound: false, x: 0.5, y: 0.30, width: 0.05, height: 0.13)]
        ),
        BodyZone(
            district: .core,
            front: [BodyPart(isRound: false, x: 0.5, y: 0.315, width: 0.17, height: 0.13)],
            back: []
        ),
        BodyZone(
            district: .schiena,
            front: [],
            back: [BodyPart(isRound: false, x: 0.5, y: 0.405, width: 0.16, height: 0.06)]
        ),
        BodyZone(
            district: .anche,
            front: [BodyPart(isRound: false, x: 0.5, y: 0.42, width: 0.19, height: 0.06)],
            back: [BodyPart(isRound: false, x: 0.5, y: 0.42, width: 0.19, height: 0.06)]
        ),
        BodyZone(
            district: .glutei,
            front: [],
            back: [
                BodyPart(isRound: true, x: 0.455, y: 0.475, width: 0.085, height: 0.045),
                BodyPart(isRound: true, x: 0.545, y: 0.475, width: 0.085, height: 0.045)
            ]
        ),
        BodyZone(
            district: .polsi,
            front: [
                BodyPart(isRound: true, x: 0.245, y: 0.40, width: 0.055, height: 0.045),
                BodyPart(isRound: true, x: 0.755, y: 0.40, width: 0.055, height: 0.045)
            ],
            back: [
                BodyPart(isRound: true, x: 0.245, y: 0.40, width: 0.055, height: 0.045),
                BodyPart(isRound: true, x: 0.755, y: 0.40, width: 0.055, height: 0.045)
            ]
        ),
        BodyZone(
            district: .ginocchia,
            front: [
                BodyPart(isRound: true, x: 0.445, y: 0.575, width: 0.07, height: 0.05),
                BodyPart(isRound: true, x: 0.555, y: 0.575, width: 0.07, height: 0.05)
            ],
            back: [
                BodyPart(isRound: true, x: 0.445, y: 0.575, width: 0.07, height: 0.05),
                BodyPart(isRound: true, x: 0.555, y: 0.575, width: 0.07, height: 0.05)
            ]
        ),
        BodyZone(
            district: .caviglie,
            front: [
                BodyPart(isRound: false, x: 0.445, y: 0.815, width: 0.06, height: 0.03),
                BodyPart(isRound: false, x: 0.555, y: 0.815, width: 0.06, height: 0.03)
            ],
            back: [
                BodyPart(isRound: false, x: 0.445, y: 0.815, width: 0.06, height: 0.03),
                BodyPart(isRound: false, x: 0.555, y: 0.815, width: 0.06, height: 0.03)
            ]
        ),
        BodyZone(
            district: .piedi,
            front: [
                BodyPart(isRound: true, x: 0.44, y: 0.87, width: 0.10, height: 0.04),
                BodyPart(isRound: true, x: 0.56, y: 0.87, width: 0.10, height: 0.04)
            ],
            back: [
                BodyPart(isRound: true, x: 0.44, y: 0.87, width: 0.10, height: 0.04),
                BodyPart(isRound: true, x: 0.56, y: 0.87, width: 0.10, height: 0.04)
            ]
        )
    ]

    /// I minuti per distretto nelle ultime quattro settimane, letti dalle sessioni.
    static func minutes(
        sessions: [WorkoutSession],
        exercises: [Exercise],
        days: Int = 28
    ) -> [MuscleDistrict: Int] {
        let calendar = Calendar.current
        guard let start = calendar.date(byAdding: .day, value: -days, to: Date()) else { return [:] }

        var districts: [String: MuscleDistrict] = [:]
        for exercise in exercises {
            districts[exercise.uid] = exercise.district
        }

        var minutes: [MuscleDistrict: Int] = [:]
        for session in sessions where session.startedAt >= start {
            for entry in session.entries {
                guard let district = districts[entry.exerciseID] else { continue }
                minutes[district, default: 0] += max(0, entry.seconds) / 60
            }
        }

        return minutes
    }

    /// Il fastidio medio per distretto nelle ultime quattro settimane.
    static func pain(sessions: [WorkoutSession], days: Int = 28) -> [MuscleDistrict: Double] {
        let calendar = Calendar.current
        guard let start = calendar.date(byAdding: .day, value: -days, to: Date()) else { return [:] }

        var totals: [MuscleDistrict: (sum: Int, count: Int)] = [:]
        for session in sessions where session.startedAt >= start {
            for entry in session.painEntries where entry.level > 0 {
                let current = totals[entry.district] ?? (0, 0)
                totals[entry.district] = (current.sum + entry.level, current.count + 1)
            }
        }

        var averages: [MuscleDistrict: Double] = [:]
        for (district, value) in totals {
            averages[district] = Double(value.sum) / Double(max(1, value.count))
        }

        return averages
    }

    /// Quante sessioni con dolore hanno segnato quel distretto.
    static func painSessions(
        for district: MuscleDistrict,
        sessions: [WorkoutSession],
        days: Int = 28
    ) -> Int {
        let calendar = Calendar.current
        guard let start = calendar.date(byAdding: .day, value: -days, to: Date()) else { return 0 }

        return sessions.filter { session in
            session.startedAt >= start
                && session.painEntries.contains { $0.district == district && $0.level > 0 }
        }
        .count
    }

    /// Quanti esercizi della libreria lavorano su quel distretto.
    static func exerciseCount(for district: MuscleDistrict, exercises: [Exercise]) -> Int {
        exercises.filter { $0.district == district }.count
    }
}
