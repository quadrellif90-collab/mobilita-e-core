//
//  CoreEnums.swift
//  Mobilità e Core
//

import SwiftUI

enum MuscleDistrict: String, Codable, CaseIterable, Identifiable, Hashable {
    case collo, spalle, scapole, colonna, schiena, core, glutei, anche, ginocchia, caviglie, piedi, polsi, fullBody

    var id: String { rawValue }

    var title: String {
        switch self {
        case .collo: return "Collo"
        case .spalle: return "Spalle"
        case .scapole: return "Scapole"
        case .colonna: return "Colonna"
        case .schiena: return "Schiena"
        case .core: return "Core"
        case .glutei: return "Glutei"
        case .anche: return "Anche"
        case .ginocchia: return "Ginocchia"
        case .caviglie: return "Caviglie"
        case .piedi: return "Piedi"
        case .polsi: return "Polsi"
        case .fullBody: return "Corpo intero"
        }
    }

    var symbol: String {
        switch self {
        case .collo, .colonna, .schiena: return "figure.mind.and.body"
        case .spalle, .scapole: return "figure.arms.open"
        case .core: return "figure.core.training"
        case .glutei: return "figure.pilates"
        case .anche: return "figure.flexibility"
        case .ginocchia: return "figure.strengthtraining.functional"
        case .caviglie, .piedi: return "figure.walk"
        case .polsi: return "hand.raised.fill"
        case .fullBody: return "figure.run"
        }
    }
}

enum ExerciseCategory: String, Codable, CaseIterable, Identifiable, Hashable {
    case mobilita, stabilita, core, tonificazione, prevenzione, stretching, recupero

    var id: String { rawValue }

    var title: String {
        switch self {
        case .mobilita: return "Mobilità"
        case .stabilita: return "Stabilità"
        case .core: return "Core"
        case .tonificazione: return "Tonificazione"
        case .prevenzione: return "Prevenzione"
        case .stretching: return "Stretching"
        case .recupero: return "Recupero"
        }
    }

    var tint: Color {
        switch self {
        case .mobilita: return Palette.teal
        case .stabilita: return Palette.indigo
        case .core: return Palette.orange
        case .tonificazione: return Palette.blue
        case .prevenzione: return Palette.green
        case .stretching: return Palette.purple
        case .recupero: return Palette.rose
        }
    }

    var symbol: String {
        switch self {
        case .mobilita: return "figure.flexibility"
        case .stabilita: return "figure.mind.and.body"
        case .core: return "figure.core.training"
        case .tonificazione: return "figure.strengthtraining.functional"
        case .prevenzione: return "shield.lefthalf.filled"
        case .stretching: return "figure.yoga"
        case .recupero: return "bolt.heart"
        }
    }
}

enum Equipment: String, Codable, CaseIterable, Identifiable, Hashable {
    case corpoLibero, elasticoLeggero, elasticoMedio, elasticoForte, manubri

    var id: String { rawValue }

    var title: String {
        switch self {
        case .corpoLibero: return "Corpo libero"
        case .elasticoLeggero: return "Elastico leggero"
        case .elasticoMedio: return "Elastico medio"
        case .elasticoForte: return "Elastico forte"
        case .manubri: return "Manubri"
        }
    }

    var shortTitle: String {
        switch self {
        case .corpoLibero: return "Corpo libero"
        case .elasticoLeggero: return "Elastico leggero"
        case .elasticoMedio: return "Elastico medio"
        case .elasticoForte: return "Elastico forte"
        case .manubri: return "Manubri"
        }
    }

    var usesWeight: Bool { self == .manubri }

    var symbol: String {
        switch self {
        case .corpoLibero: return "figure.mind.and.body"
        case .elasticoLeggero, .elasticoMedio, .elasticoForte: return "ellipsis"
        case .manubri: return "dumbbell.fill"
        }
    }
}


enum TrainingGoal: String, Codable, CaseIterable, Identifiable, Hashable {
    case mobilita, stabilita, core, recuperoInfortuni, prevenzione, tonificazione, cut

    var id: String { rawValue }

    var title: String {
        switch self {
        case .mobilita: return "Mobilità"
        case .stabilita: return "Stabilità"
        case .core: return "Core"
        case .recuperoInfortuni: return "Recupero infortuni"
        case .prevenzione: return "Prevenzione"
        case .tonificazione: return "Tonificazione"
        case .cut: return "Cut"
        }
    }

    var tagline: String {
        switch self {
        case .mobilita: return "Articolazioni libere"
        case .stabilita: return "Controllo e equilibrio"
        case .core: return "Centro solido"
        case .recuperoInfortuni: return "Rientro graduale"
        case .prevenzione: return "Ridurre il rischio"
        case .tonificazione: return "Forza a corpo libero"
        case .cut: return "Densità e definizione"
        }
    }

    var symbol: String {
        switch self {
        case .mobilita: return "figure.flexibility"
        case .stabilita: return "figure.mind.and.body"
        case .core: return "figure.core.training"
        case .recuperoInfortuni: return "bolt.heart"
        case .prevenzione: return "shield.lefthalf.filled"
        case .tonificazione: return "figure.strengthtraining.functional"
        case .cut: return "flame.fill"
        }
    }

    var tint: Color {
        switch self {
        case .mobilita: return Palette.teal
        case .stabilita: return Palette.indigo
        case .core: return Palette.orange
        case .recuperoInfortuni: return Palette.rose
        case .prevenzione: return Palette.green
        case .tonificazione: return Palette.blue
        case .cut: return Palette.red
        }
    }
}

enum Phase: String, Codable, CaseIterable, Identifiable, Hashable {
    case riscaldamento, lavoro, defaticamento, stretching

    var id: String { rawValue }

    var title: String {
        switch self {
        case .riscaldamento: return "Riscaldamento"
        case .lavoro: return "Lavoro"
        case .defaticamento: return "Defaticamento"
        case .stretching: return "Stretching"
        }
    }

    var subtitle: String {
        switch self {
        case .riscaldamento: return "Prepara le articolazioni"
        case .lavoro: return "Il blocco principale"
        case .defaticamento: return "Riporta i parametri alla calma"
        case .stretching: return "Allunga e chiudi"
        }
    }

    var symbol: String {
        switch self {
        case .riscaldamento: return "flame"
        case .lavoro: return "dumbbell.fill"
        case .defaticamento: return "waveform.path.ecg"
        case .stretching: return "leaf"
        }
    }

    var color: Color {
        switch self {
        case .riscaldamento: return Palette.orange
        case .lavoro: return Palette.green
        case .defaticamento: return Palette.blue
        case .stretching: return Palette.purple
        }
    }
}

enum ExerciseMode: String, Codable, CaseIterable, Identifiable, Hashable {
    case durata, reps

    var id: String { rawValue }

    var title: String {
        switch self {
        case .durata: return "A tempo"
        case .reps: return "A ripetizioni"
        }
    }

    var symbol: String {
        switch self {
        case .durata: return "timer"
        case .reps: return "repeat"
        }
    }
}

extension Int {
    /// "0:45", "12:30"
    var clockString: String {
        let total = Swift.max(0, self)
        return String(format: "%d:%02d", total / 60, total % 60)
    }

    /// "45 s", "3 min"
    var shortDurationText: String {
        if self < 90 { return "\(Swift.max(0, self)) s" }
        let minutes = Swift.max(1, Int((Double(self) / 60.0).rounded()))
        return "\(minutes) min"
    }
}


enum Sport: String, Codable, CaseIterable, Identifiable, Hashable {
    case corsa, calcio, tennis, nuoto, sci, ciclismo, snowboard, canottaggio

    var id: String { rawValue }

    var title: String {
        switch self {
        case .corsa: return "Corsa"
        case .calcio: return "Calcio"
        case .tennis: return "Tennis"
        case .nuoto: return "Nuoto"
        case .sci: return "Sci"
        case .ciclismo: return "Ciclismo"
        case .snowboard: return "Snowboard"
        case .canottaggio: return "Canottaggio"
        }
    }

    var tagline: String {
        switch self {
        case .corsa: return "Caviglie, ginocchia e catena posteriore"
        case .calcio: return "Anche, ginocchia e core nei cambi di direzione"
        case .tennis: return "Spalle, scapole e rotazioni del busto"
        case .nuoto: return "Spalle, scapole e colonna"
        case .sci: return "Ginocchia, anche e controllo del bacino"
        case .ciclismo: return "Anche, schiena e ginocchia in sella"
        case .snowboard: return "Ginocchia, caviglie e controllo del bacino"
        case .canottaggio: return "Schiena, spalle e core nella tirata"
        }
    }

    var symbol: String {
        switch self {
        case .corsa: return "figure.run"
        case .calcio: return "figure.soccer"
        case .tennis: return "figure.tennis"
        case .nuoto: return "figure.pool.swim"
        case .sci: return "figure.skiing.downhill"
        case .ciclismo: return "bicycle"
        case .snowboard: return "figure.snowboarding"
        case .canottaggio: return "figure.rower"
        }
    }

    var tint: Color {
        switch self {
        case .corsa: return Palette.teal
        case .calcio: return Palette.green
        case .tennis: return Palette.amber
        case .nuoto: return Palette.blue
        case .sci: return Palette.indigo
        case .ciclismo: return Palette.orange
        case .snowboard: return Palette.purple
        case .canottaggio: return Palette.blue
        }
    }

    /// Distretti più sollecitati dallo sport, in ordine di priorità.
    var districts: [MuscleDistrict] {
        switch self {
        case .corsa: return [.caviglie, .ginocchia, .anche, .glutei, .core, .schiena]
        case .calcio: return [.anche, .ginocchia, .glutei, .core, .caviglie, .schiena]
        case .tennis: return [.spalle, .scapole, .colonna, .core, .ginocchia, .polsi]
        case .nuoto: return [.spalle, .scapole, .colonna, .anche, .core, .schiena]
        case .sci: return [.ginocchia, .anche, .glutei, .core, .caviglie, .schiena]
        case .ciclismo: return [.anche, .schiena, .ginocchia, .colonna, .core, .caviglie]
        case .snowboard: return [.ginocchia, .caviglie, .anche, .core, .schiena, .glutei]
        case .canottaggio: return [.schiena, .spalle, .colonna, .core, .scapole, .anche]
        }
    }
}



/// Il tipo di movimento: quello che il fisioterapista chiede o vieta.
enum MovementType: String, Codable, CaseIterable, Identifiable, Hashable {
    case trazione, spinta, allungamento, rotazione, stabilizzazione, respiro

    var id: String { rawValue }

    var title: String {
        switch self {
        case .trazione: return "Trazione"
        case .spinta: return "Spinta"
        case .allungamento: return "Allungamento"
        case .rotazione: return "Rotazione"
        case .stabilizzazione: return "Stabilizzazione"
        case .respiro: return "Respiro"
        }
    }

    var detail: String {
        switch self {
        case .trazione: return "Tirare verso di sé: rematori, trazioni, aperture al muro."
        case .spinta: return "Spingere via da sé: piegamenti, squat, affondi."
        case .allungamento: return "Allungare il muscolo: stretching e mobilità lenta."
        case .rotazione: return "Ruotare: cerchi, rotazioni toraciche e del bacino."
        case .stabilizzazione: return "Tenere l'assetto: plank, equilibrio e controllo."
        case .respiro: return "Respirare: respirazione diaframmatica e box."
        }
    }

    var symbol: String {
        switch self {
        case .trazione: return "arrow.down.to.line"
        case .spinta: return "arrow.up.to.line"
        case .allungamento: return "arrow.left.and.right"
        case .rotazione: return "arrow.triangle.2.circlepath"
        case .stabilizzazione: return "figure.core.training"
        case .respiro: return "wind"
        }
    }

    var tint: Color {
        switch self {
        case .trazione: return Palette.blue
        case .spinta: return Palette.orange
        case .allungamento: return Palette.purple
        case .rotazione: return Palette.teal
        case .stabilizzazione: return Palette.indigo
        case .respiro: return Palette.green
        }
    }
}
