//
//  TechniqueImporter.swift
//  Mobilità e Core
//
//  Le tecniche scritte a mano per gli esercizi della libreria.
//

import Foundation
import SwiftData

/// Riempie tecnica, errori, respiro e versioni facili degli esercizi della libreria.
enum TechniqueImporter {
    private struct File: Decodable {
        let techniques: [Item]
    }

    private struct Item: Decodable {
        let id: String
        let tecnica: [String]
        let errori: [String]
        let respiro: String
        let piuFacile: String
        let piuDifficile: String
    }

    /// I file con la tecnica scritta a mano, letti in ordine.
    private static let files = ["ExerciseTechnique", "ExerciseTechnique2", "ExerciseTechnique3", "ExerciseTechnique4"]

    private static func items() -> [String: Item] {
        var library: [String: Item] = [:]

        for name in files {
            guard
                let url = Bundle.main.url(forResource: name, withExtension: "json"),
                let data = try? Data(contentsOf: url),
                let file = try? JSONDecoder().decode(File.self, from: data)
            else { continue }

            for item in file.techniques {
                library[item.id] = item
            }
        }

        return library
    }

    /// Scrive i testi solo dove sono vuoti, così una modifica fatta dall'editor resta.
    static func apply(context: ModelContext) {
        guard let exercises = try? context.fetch(FetchDescriptor<Exercise>()) else { return }
        guard !exercises.isEmpty else { return }

        let library = items()
        guard !library.isEmpty else { return }

        var changed = false

        for exercise in exercises {
            guard let item = library[exercise.uid] else { continue }
            guard exercise.technique.isEmpty, exercise.mistakes.isEmpty else { continue }

            exercise.technique = item.tecnica.joined(separator: "\n")
            exercise.mistakes = item.errori.joined(separator: "\n")
            exercise.breathing = item.respiro
            exercise.easierText = item.piuFacile
            exercise.harderText = item.piuDifficile
            changed = true
        }

        if changed {
            try? context.save()
        }
    }
}
