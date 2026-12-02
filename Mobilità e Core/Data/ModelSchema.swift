//
//  ModelSchema.swift
//  Mobilità e Core
//
//  La versione dello schema dei dati e il piano di migrazione.
//

import Foundation
import SwiftData

/// I modelli di oggi sono la versione 1 dello schema. Quando cambiano si
/// aggiunge una versione nuova e uno stage di migrazione, così i dati sul
/// telefono e su iCloud non si perdono.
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

/// Il piano di migrazione dello schema.
enum AppMigrationPlan: SchemaMigrationPlan {
    static var schemas: [any VersionedSchema.Type] {
        [SchemaV1.self]
    }

    static var stages: [MigrationStage] {
        []
    }
}
