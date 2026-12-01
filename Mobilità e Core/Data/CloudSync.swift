//
//  CloudSync.swift
//  Mobilità e Core
//

import Foundation
import SwiftData

enum CloudSync {
    /// Contenitore iCloud dell'app, lo stesso dichiarato negli entitlement.
    static let containerIdentifier = "iCloud.com.organizationName.Mobilit--e-Core"

    static var schema: Schema {
        Schema([
            Exercise.self,
            Workout.self,
            WorkoutSession.self,
            ProgressPhoto.self,
            BodyMeasurement.self
        ])
    }

    /// Contenitore con il database privato di CloudKit. Se CloudKit non è
    /// disponibile l'app continua sull'archivio locale e lo segnala nelle impostazioni.
    static func makeContainer() -> ModelContainer {
        let schema = schema

        do {
            let cloudConfiguration = ModelConfiguration(
                schema: schema,
                cloudKitDatabase: .private(containerIdentifier)
            )
            return try ModelContainer(for: schema, configurations: [cloudConfiguration])
        } catch {
            CloudSyncMonitor.shared.reportContainerError(error.localizedDescription)
        }

        do {
            let localConfiguration = ModelConfiguration(schema: schema, cloudKitDatabase: .none)
            return try ModelContainer(for: schema, configurations: [localConfiguration])
        } catch {
            fatalError("Non riesco ad aprire l'archivio locale: \(error)")
        }
    }
}
