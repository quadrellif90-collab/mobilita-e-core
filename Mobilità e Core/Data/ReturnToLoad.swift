//
//  ReturnToLoad.swift
//  Mobilità e Core
//
//  Il ritorno al carico dopo l'infortunio, in tre tappe.
//

import Foundation

/// Una tappa del ritorno: mobilità dolce, carico leggero o carico pieno.
enum ReturnStage: Int, Codable, CaseIterable, Identifiable, Hashable {
    case mobilita = 1, leggero = 2, pieno = 3

    var id: Int { rawValue }

    var title: String {
        switch self {
        case .mobilita: return "Mobilità dolce"
        case .leggero: return "Carico leggero"
        case .pieno: return "Carico pieno"
        }
    }

    var detail: String {
        switch self {
        case .mobilita:
            return "Dieci minuti di mobilità e respiro, nessun carico sulla zona: si scioglie il fastidio senza chiedere forza."
        case .leggero:
            return "Metà delle serie e recuperi lunghi, mai sulla zona: si riprende il gesto senza forzare."
        case .pieno:
            return "La scheda come prima, con una serie in meno la prima settimana: si torna al carico pieno solo se il fastidio resta basso."
        }
    }

    var symbol: String {
        switch self {
        case .mobilita: return "figure.flexibility"
        case .leggero: return "figure.walk"
        case .pieno: return "figure.strengthtraining.functional"
        }
    }
}

/// Il ritorno al carico cominciato il giorno tale, con la zona da proteggere.
struct ReturnToLoad: Codable, Equatable {
    var stageRaw: Int = ReturnStage.mobilita.rawValue
    var districtRaw: String = ""
    var startedAt: Date = Date()

    static let key = "returnToLoad"

    var stage: ReturnStage {
        ReturnStage(rawValue: stageRaw) ?? .mobilita
    }

    var district: MuscleDistrict? {
        MuscleDistrict(rawValue: districtRaw)
    }

    /// "Iniziato il 9 nov · carico leggero · Ginocchia", oppure senza zona.
    var summary: String {
        let date = startedAt.formatted(date: .abbreviated, time: .omitted)
        let zone = district.map { " · \($0.title)" } ?? ""
        return "Iniziato il \(date) · \(stage.title.lowercased())\(zone)"
    }

    /// Le settimane passate dall'inizio del ritorno.
    var weeks: Int {
        max(0, Int(Date().timeIntervalSince(startedAt) / (7 * 24 * 3600)))
    }

    static func load() -> ReturnToLoad? {
        guard
            let data = UserDefaults.standard.data(forKey: key),
            let plan = try? JSONDecoder().decode(ReturnToLoad.self, from: data)
        else { return nil }

        return plan
    }

    func save() {
        guard let data = try? JSONEncoder().encode(self) else { return }
        UserDefaults.standard.set(data, forKey: ReturnToLoad.key)
    }

    static func clear() {
        UserDefaults.standard.removeObject(forKey: key)
    }
}

/// Le regole del ritorno: il fastidio indicato decide la tappa da cui si parte.
enum ReturnToLoadPlanner {
    /// La tappa da cui ripartire: sopra sette mobilità dolce, da quattro
    /// carico leggero, sotto carico pieno.
    static func stage(for pain: Int) -> ReturnStage {
        switch pain {
        case 7...: return .mobilita
        case 4...6: return .leggero
        default: return .pieno
        }
    }

    /// Il consiglio della tappa, in una frase.
    static func advice(_ stage: ReturnStage, district: MuscleDistrict?) -> String {
        let zone = district.map { " sulla zona \($0.title.lowercased())" } ?? ""

        switch stage {
        case .mobilita:
            return "Il fastidio è alto: comincia dalla mobilità dolce, senza carico\(zone). Due sedute a settimana bastano, e ogni volta che il fastidio scende sotto quattro passi alla tappa dopo."
        case .leggero:
            return "Il fastidio è medio: puoi riprendere il gesto con metà delle serie e recuperi lunghi, senza caricare\(zone). Quando il fastidio resta sotto quattro per una settimana, passa al carico pieno."
        case .pieno:
            return "Il fastidio è basso: puoi tornare alla scheda come prima, con una serie in meno la prima settimana. Se il fastidio risale, torna alla tappa del carico leggero\(zone)."
        }
    }
}
