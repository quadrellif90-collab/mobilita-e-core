//
//  MovementImporter.swift
//  Mobilità e Core
//
//  La tabella dei movimenti scritta a mano, per tutti e 114 gli esercizi.
//

import Foundation

enum MovementImporter {
    /// La tabella: identificativo dell'esercizio → tipi di movimento.
    static func mapping() -> [String: [String]] {
        guard
            let url = Bundle.main.url(forResource: "ExerciseMovements", withExtension: "json"),
            let data = try? Data(contentsOf: url),
            let raw = try? JSONDecoder().decode([String: [String]].self, from: data)
        else { return [:] }

        return raw
    }
}
