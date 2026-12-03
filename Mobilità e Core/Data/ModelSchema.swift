//
//  ModelSchema.swift
//  Mobilità e Core
//
//  La versione dello schema dei dati e il piano di migrazione.
//

import Foundation
import SwiftData

/// I modelli di oggi sono la versione 1 dello schema. Quando cambiano si
/// aggiunge una versione nuova; la migrazione la fa SwiftData da sola (un piano
/// senza stage la bloccherebbe, e l'archivio non si aprirebbe più).
enum SchemaV1: VersionedSchema {
    static var versionIdentifier: Schema.Version {
        Schema.Version(1, 0, 0)
    }

    static var models: [any PersistentModel.Type] {
        [
            Exercise.self,
            Workout.self,
            WorkoutSession.self,
            ProgressPhoto.self,
            BodyMeasurement.self
        ]
    }
}
