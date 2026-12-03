//
//  CloudSync.swift
//  Mobilità e Core
//

import Foundation
import SwiftData

enum CloudSync {
    /// Contenitore iCloud dell'app, lo stesso dichiarato negli entitlement.
    static let containerIdentifier = "iCloud.com.organizationName.Mobilit--e-Core"

    /// Il nome del database. Cambiandolo l'app riparte da un archivio nuovo: un
    /// archivio che una versione prima non riesce più ad aprire (per uno schema
    /// cambiato) faceva chiudere l'app all'avvio, e su iOS il file vecchio viene
    /// toccato solo da chi lo apre. I dati vecchi restano sul telefono, nel file
    /// dell'archivio delle versioni prima.
    private static let storeConfigurationName = "MobilitaECore2"

    private static let storeName = "MobilitaECore2.store"

    static var schema: Schema {
        Schema(versionedSchema: SchemaV1.self)
    }

    /// Lo schema senza versione, per riaprire un archivio di una versione prima.
    static var plainSchema: Schema {
        Schema(SchemaV1.models)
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
                storeConfigurationName,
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

        let localConfiguration = ModelConfiguration(
            storeConfigurationName,
            schema: schema,
            cloudKitDatabase: .none
        )
        if let container = try? ModelContainer(
            for: schema,
            configurations: [localConfiguration]
        ) {
            return container
        }

        // Archivio scritto da una versione precedente: si riapre con lo schema
        // semplice, lasciando a SwiftData la migrazione leggera.
        let plainConfiguration = ModelConfiguration(
            storeConfigurationName,
            schema: plainSchema,
            cloudKitDatabase: .none
        )
        if let container = try? ModelContainer(
            for: plainSchema,
            configurations: [plainConfiguration]
        ) {
            CloudSyncMonitor.shared.reportContainerError(
                "Ho aperto l'archivio con lo schema precedente: i dati restano, la sincronizzazione si ferma."
            )
            return container
        }

        // L'archivio non si apre: lo si mette da parte con la data nel nome e se
        // ne crea uno nuovo, così l'app parte lo stesso.
        if let aside = setAsideStore(),
           let container = try? ModelContainer(
               for: schema,
               configurations: [
                   ModelConfiguration(
                       storeConfigurationName,
                       schema: schema,
                       cloudKitDatabase: .none
                   )
               ]
           ) {
            CloudSyncMonitor.shared.reportContainerError(
                "L'archivio non si apriva: l'ho messo da parte in «\(aside.lastPathComponent)» e ne ho creato uno nuovo. Da Impostazioni → Archivio puoi rimetterlo al suo posto."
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

    // MARK: - Archivio messo da parte

    /// Vero quando c'è un archivio messo da parte perché non si apriva.
    static func hasAsideStore() -> Bool {
        asideStores().last != nil
    }

    /// Il nome dell'ultimo archivio messo da parte.
    static func asideName() -> String? {
        asideStores().last?.lastPathComponent
    }

    /// Rimette al suo posto l'ultimo archivio messo da parte, e mette da parte
    /// quello nuovo creato nel frattempo: vale al prossimo avvio dell'app.
    @discardableResult
    static func restoreAside() -> String? {
        guard let aside = asideStores().last else { return nil }

        _ = moveStoreFiles(from: storeName, to: "default-\(stamp()).store")
        guard moveStoreFiles(from: aside.lastPathComponent, to: storeName) else { return nil }

        return aside.lastPathComponent
    }

    /// Sposta l'archivio che non si apre accanto a sé, con la data nel nome.
    private static func setAsideStore() -> URL? {
        let name = "default-\(stamp()).store"
        guard moveStoreFiles(from: storeName, to: name) else { return nil }

        return URL.applicationSupportDirectory.appending(path: name)
    }

    /// Sposta i file dell'archivio, con i suoi -shm e -wal.
    @discardableResult
    private static func moveStoreFiles(from name: String, to newName: String) -> Bool {
        let folder = URL.applicationSupportDirectory
        let fileManager = FileManager.default

        let source = folder.appending(path: name)
        guard fileManager.fileExists(atPath: source.path(percentEncoded: false)) else { return false }

        do {
            try fileManager.moveItem(at: source, to: folder.appending(path: newName))

            for extra in ["-shm", "-wal"] {
                let companion = folder.appending(path: name + extra)

                if fileManager.fileExists(atPath: companion.path(percentEncoded: false)) {
                    try? fileManager.moveItem(at: companion, to: folder.appending(path: newName + extra))
                }
            }

            return true
        } catch {
            return false
        }
    }

    private static func asideStores() -> [URL] {
        let folder = URL.applicationSupportDirectory

        guard let files = try? FileManager.default.contentsOfDirectory(
            at: folder,
            includingPropertiesForKeys: nil
        ) else { return [] }

        return files
            .filter { $0.lastPathComponent.hasPrefix("default-") && $0.pathExtension == "store" }
            .sorted { $0.lastPathComponent < $1.lastPathComponent }
    }

    private static func stamp() -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyyMMdd-HHmmss"
        return formatter.string(from: Date())
    }

    /// Nella variante per il sideload iCloud non c'è: il database sta solo sul
    /// telefono, così l'app non chiede un contenitore che non può esistere.
    /// Anche sul simulatore iCloud non c'è, e chiederlo faceva chiudere l'app.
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
