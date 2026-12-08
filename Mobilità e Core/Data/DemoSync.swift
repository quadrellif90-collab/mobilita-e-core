//
//  DemoSync.swift
//  Mobilità e Core
//
//  Riempie da solo le dimostrazioni di tutti gli esercizi.
//

import Foundation
import SwiftData

/// Riempie da solo le dimostrazioni di tutti gli esercizi che non ce l'hanno:
/// parte al primo avvio e poi una volta al mese, senza far toccare niente.
/// Le immagini arrivano dal catalogo libero di wger.de (CC BY-SA 4).
@MainActor
enum DemoSync {
    private static let key = "demoSyncDate"
    /// Vero quando l'ultimo giro non ha trovato niente: si riprova prima,
    /// senza ripetere il catalogo a ogni avvio.
    private static let emptyKey = "demoSyncEmpty"

    private static let month: TimeInterval = 30 * 24 * 3600
    private static let week: TimeInterval = 7 * 24 * 3600

    static func runIfNeeded(context: ModelContext) async {
        guard !DemoLibrary.shared.isDownloading else { return }

        let defaults = UserDefaults.standard
        let wait = defaults.bool(forKey: emptyKey) ? week : month

        if let last = defaults.object(forKey: key) as? Date,
           Date().timeIntervalSince(last) < wait {
            return
        }

        guard
            let exercises = try? context.fetch(FetchDescriptor<Exercise>()),
            !exercises.isEmpty
        else { return }

        let missing = exercises.filter { $0.gifData == nil }

        guard !missing.isEmpty else {
            stamp(found: true)
            return
        }

        let found = await DemoLibrary.shared.matches(for: missing.map(\.name))
        var saved = 0

        for exercise in missing {
            guard
                let demo = found[exercise.name],
                let url = demo.image,
                let (data, _) = try? await URLSession.shared.data(from: url)
            else { continue }

            exercise.gifData = data
            ExerciseImageCache.clear(uid: exercise.uid)
            saved += 1
        }

        if saved > 0 {
            try? context.save()
        }

        // La data si scrive anche quando non si è trovato niente: senza, il
        // catalogo intero tornerebbe a ogni avvio.
        stamp(found: saved > 0)
    }

    private static func stamp(found: Bool) {
        let defaults = UserDefaults.standard
        defaults.set(Date(), forKey: key)
        defaults.set(!found, forKey: emptyKey)
    }
}
