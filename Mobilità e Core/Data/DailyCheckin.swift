//
//  DailyCheckin.swift
//  Mobilità e Core
//
//  Come stai oggi: la domanda prima di ogni giornata di allenamento.
//

import Foundation

/// Quello che è cambiato dall'ultima volta: niente, meglio, peggio, un
/// infortunio nuovo oppure una malattia.
enum CheckinChange: String, Codable, CaseIterable, Identifiable, Hashable {
    case nessuno, meglio, peggio, infortunio, malattia

    var id: String { rawValue }

    var title: String {
        switch self {
        case .nessuno: return "Niente di nuovo"
        case .meglio: return "Sto meglio"
        case .peggio: return "Sto peggio"
        case .infortunio: return "Nuovo infortunio"
        case .malattia: return "Malattia"
        }
    }

    var detail: String {
        switch self {
        case .nessuno: return "Nessun cambiamento dall'ultima volta."
        case .meglio: return "Il fastidio o la mobilità sono migliorati."
        case .peggio: return "Qualcosa è peggiorato: conviene alleggerire."
        case .infortunio: return "La zona va protetta, e conviene sentire il fisioterapista."
        case .malattia: return "Febbre o influenza: meglio recuperare, senza carico."
        }
    }

    var symbol: String {
        switch self {
        case .nessuno: return "checkmark.circle"
        case .meglio: return "arrow.up.right"
        case .peggio: return "arrow.down.right"
        case .infortunio: return "bandage"
        case .malattia: return "thermometer"
        }
    }
}

/// La scheda di oggi dopo le domande: intera, con meno serie oppure di recupero.
enum DailySession {
    case full(Workout)
    case lighter(Workout, sets: Int)
    case recovery(Workout)

    var workout: Workout {
        switch self {
        case .full(let workout), .lighter(let workout, _), .recovery(let workout):
            return workout
        }
    }

    var isRecovery: Bool {
        if case .recovery = self { return true }
        return false
    }

    var title: String {
        switch self {
        case .full: return "La scheda intera"
        case .lighter(_, let sets): return sets == 1 ? "Una serie in meno" : "Due serie in meno"
        case .recovery: return "Seduta di recupero"
        }
    }

    var detail: String {
        switch self {
        case .full:
            return "Come stai oggi non cambia la scheda."
        case .lighter:
            return "Una serie in meno per ogni esercizio, così il carico resta sotto controllo."
        case .recovery:
            return "Mobilità dolce e respiro, senza carico: il recupero viene prima dell'allenamento."
        }
    }
}

/// Come stai oggi, chiesto prima di ogni giornata di allenamento: come ti
/// senti, il fastidio, cosa è cambiato, se serve il fisioterapista e una nota.
/// Da qui la scheda di oggi si alleggerisce o diventa una seduta di recupero.
struct DailyCheckin: Codable, Equatable {
    /// Il giorno delle domande: tornano il giorno dopo.
    var day: Date = Calendar.current.startOfDay(for: Date())
    /// Come ti senti, da 1 (scarico) a 5 (alla grande).
    var feeling: Int = 3
    /// Il fastidio di oggi, da 0 a 10.
    var painLevel: Int = 0
    /// La zona del fastidio, vuota quando non c'è.
    var districtRaw: String = ""
    /// Quello che è cambiato dall'ultima volta.
    var changeRaw: String = CheckinChange.nessuno.rawValue
    /// Vero quando serve una revisione del fisioterapista.
    var needsPhysio: Bool = false
    /// Cosa vuoi segnare, in una riga.
    var note: String = ""
    /// I piccoli muscoli con fastidio, scelti sulla figura.
    var spotRaws: [String]?
    var createdAt: Date = Date()

    static let key = "dailyCheckin"

    /// Le risposte possibili a «come ti senti».
    static let feelings = [1, 2, 3, 4, 5]

    var district: MuscleDistrict? {
        MuscleDistrict(rawValue: districtRaw)
    }

    /// I piccoli muscoli con fastidio, dentro la zona.
    var spots: Set<MuscleSpot> {
        Set((spotRaws ?? []).compactMap { MuscleSpot(rawValue: $0) })
    }

    var change: CheckinChange {
        CheckinChange(rawValue: changeRaw) ?? .nessuno
    }

    /// Vero quando le domande sono di oggi: ieri non contano più.
    var isToday: Bool {
        Calendar.current.isDateInToday(day)
    }

    /// Vero quando oggi conviene recuperare invece di allenarsi: malattia,
    /// fastidio alto oppure una giornata scarica.
    var needsRest: Bool {
        change == .malattia || painLevel >= 8 || feeling <= 1
            || (change == .infortunio && painLevel >= 7)
    }

    /// Le serie da togliere a ogni esercizio: due nelle giornate difficili.
    var setReduction: Int {
        if needsRest || painLevel >= 7 || feeling <= 1 { return 2 }
        if painLevel >= 4 || feeling <= 2 || change == .peggio || change == .infortunio {
            return 1
        }
        return 0
    }

    /// "Scarico", "Stanco", "Nella norma", "Bene" oppure "Alla grande".
    var feelingTitle: String {
        DailyCheckin.feelingTitle(feeling)
    }

    static func feelingTitle(_ value: Int) -> String {
        switch value {
        case 1: return "Scarico"
        case 2: return "Stanco"
        case 4: return "Bene"
        case 5: return "Alla grande"
        default: return "Nella norma"
        }
    }

    /// "Bene · fastidio 6 su 10: ginocchia · sto peggio".
    var summary: String {
        var parts = [feelingTitle]

        if painLevel > 0 {
            var pain = district.map { "fastidio \(painLevel) su 10: \($0.title.lowercased())" }
                ?? "fastidio \(painLevel) su 10"

            if !spots.isEmpty {
                pain += " · \(spots.map { $0.title.lowercased() }.sorted().joined(separator: ", "))"
            }
            parts.append(pain)
        }
        if change != .nessuno {
            parts.append(change.title.lowercased())
        }
        if needsPhysio {
            parts.append("serve una revisione del fisioterapista")
        }

        return parts.joined(separator: " · ")
    }

    /// Cosa cambia nella scheda di oggi, in una frase.
    var adaptationText: String {
        if needsRest {
            return "Oggi meglio recuperare: la scheda diventa una seduta di mobilità dolce."
        }

        switch setReduction {
        case 2: return "Tolgo due serie a ogni esercizio."
        case 1: return "Tolgo una serie a ogni esercizio."
        default: return "La scheda resta come è."
        }
    }

    /// La scheda da passare al player: intera, con meno serie o di recupero.
    /// Le indicazioni del fisioterapista restano a carico della scheda stessa.
    func session(for workout: Workout, exercises: [Exercise]) -> DailySession {
        if needsRest {
            let routine = TodayRoutinePlanner.suggestion(
                profile: Profile.load(),
                exercises: exercises,
                minutes: 10,
                pain: district.map { [$0: max(1, painLevel)] } ?? [:],
                weak: [],
                ownedMask: OwnedEquipment.allMask,
                dayIndex: WeeklyProgram.todayIndex()
            )

            if routine.isAvailable {
                return .recovery(routine.workout().withGoal(.recuperoInfortuni))
            }
        }

        guard setReduction > 0 else { return .full(workout) }

        let blocks = workout.blocks.map { block -> BlockPlan in
            var copy = block
            copy.sets = max(1, block.sets - setReduction)
            return copy
        }

        return .lighter(workout.copying(blocks), sets: setReduction)
    }

    /// Le domande di oggi, oppure nil quando non sono ancora state fatte.
    static func load() -> DailyCheckin? {
        guard
            let data = UserDefaults.standard.data(forKey: key),
            let checkin = try? JSONDecoder().decode(DailyCheckin.self, from: data),
            checkin.isToday
        else { return nil }

        return checkin
    }

    func save() {
        guard let data = try? JSONEncoder().encode(self) else { return }
        UserDefaults.standard.set(data, forKey: DailyCheckin.key)
    }

    static func clear() {
        UserDefaults.standard.removeObject(forKey: key)
    }
}

private extension Workout {
    /// Una copia con altri blocchi, per il player di oggi: non viene salvata.
    func copying(_ blocks: [BlockPlan]) -> Workout {
        Workout(
            title: title,
            subtitle: subtitle,
            focus: focus,
            goal: goal,
            isPreset: false,
            blocks: blocks,
            sport: sport,
            isCircuit: isCircuit,
            rounds: rounds,
            roundRestSeconds: roundRestSeconds
        )
    }

    /// Una copia con un altro obiettivo: la seduta di recupero di oggi.
    func withGoal(_ newGoal: TrainingGoal) -> Workout {
        Workout(
            title: title,
            subtitle: subtitle,
            focus: focus,
            goal: newGoal,
            isPreset: false,
            blocks: blocks,
            sport: sport,
            isCircuit: isCircuit,
            rounds: rounds,
            roundRestSeconds: roundRestSeconds
        )
    }
}
