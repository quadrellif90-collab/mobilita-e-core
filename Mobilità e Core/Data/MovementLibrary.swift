//
//  MovementLibrary.swift
//  Mobilità e Core
//
//  I movimenti degli esercizi, letti dalla tabella scritta a mano.
//

import Foundation

/// I movimenti degli esercizi, presi da `ExerciseMovements.json`: la tabella si
/// legge una volta sola e resta in memoria, così nessun campo cambia nei dati.
enum MovementLibrary {
    private static let table: [String: [String]] = MovementImporter.mapping()

    static func movements(for uid: String) -> Set<MovementType> {
        Set((table[uid] ?? []).compactMap { MovementType(rawValue: $0) })
    }
}
