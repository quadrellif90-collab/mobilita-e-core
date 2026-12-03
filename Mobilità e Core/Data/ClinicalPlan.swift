//
//  ClinicalPlan.swift
//  Mobilità e Core
//
//  Quello che ha chiesto il fisioterapista: zona, fastidio e movimenti.
//

import Foundation

/// La prescrizione del fisioterapista o del medico: la zona che fa male, quanto,
/// i movimenti da fare e quelli da evitare. Resta nelle preferenze del telefono.
struct ClinicalPlan: Codable, Equatable {
    /// La zona indicata, vuota quando non c'è.
    var districtRaw: String = ""
    /// Il fastidio indicato dal dottore, da 0 a 10.
    var painLevel: Int = 0
    /// I movimenti consigliati.
    var doRaws: [String] = []
    /// I movimenti da evitare.
    var avoidRaws: [String] = []
    /// Cosa ha scritto il fisioterapista, in una riga.
    var note: String = ""
    var createdAt: Date = Date()
    /// I piccoli muscoli indicati sulla figura, se il dottore è stato preciso.
    var spotRaws: [String]?

    static let key = "clinicalPlan"
    /// Vero quando le domande del fisioterapista sono già state chieste
    /// almeno una volta prima di generare.
    static let askedKey = "clinicalAsked"

    var district: MuscleDistrict? {
        MuscleDistrict(rawValue: districtRaw)
    }

    var wanted: Set<MovementType> {
        Set(doRaws.compactMap { MovementType(rawValue: $0) })
    }

    var avoided: Set<MovementType> {
        Set(avoidRaws.compactMap { MovementType(rawValue: $0) })
    }

    /// La zona indicata, come distretto da proteggere nel generatore.
    var protectedDistricts: Set<MuscleDistrict> {
        district.map { [$0] } ?? []
    }

    /// I piccoli muscoli indicati, dentro la zona.
    var spots: Set<MuscleSpot> {
        Set((spotRaws ?? []).compactMap { MuscleSpot(rawValue: $0) })
    }

    /// Vero quando c'è almeno una cosa indicata.
    var isActive: Bool {
        district != nil || !wanted.isEmpty || !avoided.isEmpty || !note.isEmpty
            || !spots.isEmpty
    }

    /// "Ginocchia · fastidio 6 · fare trazione e stabilizzazione".
    var summary: String {
        guard isActive else { return "Nessuna indicazione" }

        var parts: [String] = []

        if let district {
            parts.append(district.title)
        }
        if !spots.isEmpty {
            parts.append(spots.map { $0.title.lowercased() }.sorted().joined(separator: ", "))
        }
        if painLevel > 0 {
            parts.append("fastidio \(painLevel) su 10")
        }
        if !wanted.isEmpty {
            parts.append("fare \(wanted.map { $0.title.lowercased() }.sorted().joined(separator: ", "))")
        }
        if !avoided.isEmpty {
            parts.append("evitare \(avoided.map { $0.title.lowercased() }.sorted().joined(separator: ", "))")
        }
        if !note.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            parts.append("«\(note.trimmingCharacters(in: .whitespacesAndNewlines))»")
        }

        return parts.joined(separator: " · ")
    }

    /// Vero quando la scheda lavora la zona indicata o fa solo i movimenti da
    /// evitare: prima di iniziare, la scheda va adattata.
    func conflicts(with blocks: [BlockPlan]) -> Bool {
        guard isActive else { return false }

        return blocks.contains { block in
            if let district, block.district == district {
                return true
            }

            let movements = MovementLibrary.movements(for: block.exerciseID)
            return !avoided.isEmpty && !movements.isEmpty && movements.isSubset(of: avoided)
        }
    }

    /// La scheda senza i blocchi che lavorano la zona o i movimenti da evitare:
    /// se resterebbe vuota, la scheda resta intera.
    func adapting(_ blocks: [BlockPlan]) -> [BlockPlan] {
        guard isActive else { return blocks }

        let kept = blocks.filter { block in
            if let district, block.district == district {
                return false
            }

            let movements = MovementLibrary.movements(for: block.exerciseID)
            return avoided.isEmpty || movements.isEmpty || !movements.isSubset(of: avoided)
        }

        return kept.isEmpty ? blocks : kept
    }

    static func load() -> ClinicalPlan? {
        guard
            let data = UserDefaults.standard.data(forKey: key),
            let plan = try? JSONDecoder().decode(ClinicalPlan.self, from: data),
            plan.isActive
        else { return nil }

        return plan
    }

    func save() {
        guard isActive else {
            ClinicalPlan.clear()
            return
        }

        guard let data = try? JSONEncoder().encode(self) else { return }
        UserDefaults.standard.set(data, forKey: ClinicalPlan.key)
    }

    static func clear() {
        UserDefaults.standard.removeObject(forKey: key)
    }
}
