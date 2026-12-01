//
//  OwnedEquipment.swift
//  Mobilità e Core
//

import Foundation

/// Gli attrezzi che hai, scelti nelle impostazioni.
enum OwnedEquipment {
    static let key = "ownedEquipmentMask"

    /// Tutti gli attrezzi: è il valore di partenza, così il filtro non nasconde niente.
    static var allMask: Int {
        Equipment.allCases.reduce(0) { total, equipment in
            total | (1 << index(of: equipment))
        }
    }

    static func index(of equipment: Equipment) -> Int {
        Equipment.allCases.firstIndex(of: equipment) ?? 0
    }

    /// Vero quando l'attrezzo è fra quelli scelti; il corpo libero c'è sempre.
    static func owns(_ equipment: Equipment, mask: Int) -> Bool {
        guard equipment != .corpoLibero else { return true }
        return mask & (1 << index(of: equipment)) != 0
    }

    static func isOwned(_ equipment: Equipment) -> Bool {
        let stored = UserDefaults.standard.object(forKey: key) as? Int ?? allMask
        return owns(equipment, mask: stored)
    }

    /// L'attrezzo che manca, oppure nil quando l'esercizio si può fare.
    static func missing(_ equipment: Equipment) -> Equipment? {
        isOwned(equipment) ? nil : equipment
    }
}
