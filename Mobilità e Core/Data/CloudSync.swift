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
    ///
    /// Non si passa un piano di migrazione: un piano senza stage toglie a
    /// SwiftData la migrazione leggera, e un archivio scritto da una versione
    /// precedente dei modelli non si apre più (l'app si chiudeva all'avvio).
    static func makeContainer() -> ModelContainer {
        if allowsCloud {
            let cloudConfiguration = ModelConfiguration(
                schema: schema,
                cloudKitDatabase: .private(containerIdentifier)
            )

            if let container = try? ModelContainer(
                for: schema,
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
            configurations: [localConfiguration]
        ) {
            return container
        }

        // Archivio scritto da una versione precedente: si riapre con lo schema
        // semplice, lasciando a SwiftData la migrazione leggera.
        let plainConfiguration = ModelConfiguration(
            schema: CloudSync.plainSchema,
            cloudKitDatabase: .none
        )
        if let container = try? ModelContainer(
            for: CloudSync.plainSchema,
            configurations: [plainConfiguration]
        ) {
            CloudSyncMonitor.shared.reportContainerError(
                "Ho aperto l'archivio con lo schema precedente: i dati restano, la sincronizzazione si ferma."
            )
            return container
        }

        CloudSyncMonitor.shared.reportContainerError(
            "Non riesco ad aprire l'archivio: i dati restano sul telefono, l'app parte vuota."
        )

        // Meglio un'app che parte senza dati di un'app che non si apre.
        let memoryConfiguration = ModelConfiguration(isStoredInMemoryOnly: true)
        if let container = try? ModelContainer(
            for: schema,
            configurations: [memoryConfiguration]
        ) {
            return container
        }

        fatalError("Non riesco ad aprire nemmeno un archivio in memoria.")
    }

    /// Lo schema senza versione, per riaprire un archivio di una versione prima.
    static var plainSchema: Schema {
        Schema(SchemaV1.models)
    }

    /// Nella variante per il sideload iCloud non c'è: il database sta solo sul
    /// telefono, così l'app non chiede un contenitore che non può esistere.
    /// Anche sul simulatore iCloud non c'è, e chiederlo faceva chiudere l'app
    /// (i test in CI si fermavano prima di partire).
    private static var allowsCloud: Bool {
#if SIDELOAD
        return false
#else
        return !isSimulator
#endif
    }

    private static var isSimulator: Bool {
#if targetEnvironment(simulator)
        return true
#else
        return false
#endif
    }
}
