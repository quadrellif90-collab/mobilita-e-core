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

    static func runIfNeeded(context: ModelContext) async {
        guard !DemoLibrary.shared.isDownloading else { return }

        if let last = UserDefaults.standard.object(forKey: key) as? Date,
           Date().timeIntervalSince(last) < 30 * 24 * 3600 {
            return
        }

        guard
            let exercises = try? context.fetch(FetchDescriptor<Exercise>()),
            !exercises.isEmpty
        else { return }

        let missing = exercises.filter { $0.gifData == nil }

        guard !missing.isEmpty else {
            UserDefaults.standard.set(Date(), forKey: key)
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

        guard saved > 0 else { return }

        try? context.save()
        UserDefaults.standard.set(Date(), forKey: key)
    }
}
