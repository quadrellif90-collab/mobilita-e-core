//
//  MovementImporter.swift
//  Mobilità e Core
//
//  I movimenti scritti a mano, per gli esercizi della libreria.
//

import Foundation
import SwiftData

enum MovementImporter {
    /// Riempe i movimenti mancanti con la tabella scritta a mano, così anche
    /// una libreria già installata riceve trazione, spinta, rotazione e simili.
    static func apply(context: ModelContext) {
        guard let exercises = try? context.fetch(FetchDescriptor<Exercise>()) else { return }
        guard !exercises.isEmpty else { return }

        let table = mapping()
        guard !table.isEmpty else { return }

        var changed = false

        for exercise in exercises where exercise.movementRaws.isEmpty {
            guard let types = table[exercise.uid], !types.isEmpty else { continue }
            exercise.movementRaws = types
            changed = true
        }

        if changed {
            try? context.save()
        }
    }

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
