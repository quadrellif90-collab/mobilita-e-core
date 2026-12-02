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
        Schema(versionedSchema: SchemaV1.self)
    }

    /// Contenitore con il database privato di CloudKit. Se CloudKit non è
    /// disponibile l'app continua sull'archivio locale e lo segnala nelle impostazioni.
    static func makeContainer() -> ModelContainer {
        if allowsCloud {
            let cloudConfiguration = ModelConfiguration(
                schema: schema,
                cloudKitDatabase: .private(containerIdentifier)
            )

            if let container = try? ModelContainer(
                for: schema,
                migrationPlan: AppMigrationPlan.self,
                configurations: [cloudConfiguration]
            ) {
                return container
            }
            CloudSyncMonitor.shared.reportContainerError(
                "Non riesco ad aprire il database su iCloud."
            )
        }

        let localConfiguration = ModelConfiguration(schema: schema, cloudKitDatabase: .none)
        if let container = try? ModelContainer(
            for: schema,
            migrationPlan: AppMigrationPlan.self,
            configurations: [localConfiguration]
        ) {
            return container
        }

        fatalError("Non riesco ad aprire l'archivio locale.")
    }

    /// Nella variante per il sideload iCloud non c'è: il database sta solo sul
    /// telefono, così l'app non chiede un contenitore che non può esistere.
    private static var allowsCloud: Bool {
#if SIDELOAD
        return false
#else
        return true
#endif
    }
}
