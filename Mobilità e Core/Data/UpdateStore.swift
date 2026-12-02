//
//  UpdateStore.swift
//  Mobilità e Core
//
//  L'ultima release pubblicata su GitHub, per sapere se c'è una build nuova.
//

import Foundation
import Observation

/// Legge l'ultima release dal repository pubblico e la confronta con la build
/// installata. Nessun account, nessun dato personale, al massimo un controllo al
/// giorno.
@Observable
final class UpdateStore {
    static let shared = UpdateStore()

    private let repository = "quadrellif90-collab/mobilita-e-core"
    private let checkedKey = "updateCheckedAt"
    private let buildKey = "updateLatestBuild"
    private let urlKey = "updateReleaseURL"
    private let notesKey = "updateReleaseNotes"

    private(set) var latestBuild: Int?
    private(set) var releaseURL: String?
    private(set) var notes: String = ""
    private(set) var isChecking = false
    private(set) var errorMessage: String?
    private(set) var lastChecked: Date?

    private init() {
        let defaults = UserDefaults.standard

        if defaults.object(forKey: buildKey) != nil {
            latestBuild = defaults.integer(forKey: buildKey)
        }
        releaseURL = defaults.string(forKey: urlKey)
        notes = defaults.string(forKey: notesKey) ?? ""

        let stamp = defaults.double(forKey: checkedKey)
        if stamp > 0 {
            lastChecked = Date(timeIntervalSince1970: stamp)
        }
    }

    /// La build installata su questo telefono.
    var currentBuild: Int {
        Int(Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "") ?? 0
    }

    /// Vero quando su GitHub c'è una build più nuova di questa.
    var updateAvailable: Bool {
        guard let latestBuild else { return false }
        return latestBuild > currentBuild
    }

    /// Controlla l'ultima release; senza `force` lo fa al massimo una volta al giorno.
    func check(force: Bool = false) async {
        guard !isChecking else { return }

        if !force, let lastChecked, Date().timeIntervalSince(lastChecked) < 24 * 60 * 60 {
            return
        }

        guard let url = URL(string: "https://api.github.com/repos/\(repository)/releases/latest") else {
            return
        }

        isChecking = true
        defer { isChecking = false }

        var request = URLRequest(url: url)
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.setValue("MobilitaECore", forHTTPHeaderField: "User-Agent")
        request.cachePolicy = .reloadIgnoringLocalCacheData
        request.timeoutInterval = 20

        do {
            let (data, response) = try await URLSession.shared.data(for: request)

            guard let http = response as? HTTPURLResponse else {
                errorMessage = "Risposta non valida da GitHub."
                return
            }

            guard http.statusCode == 200 else {
                errorMessage = http.statusCode == 404
                    ? "Nessuna release pubblicata."
                    : "GitHub ha risposto \(http.statusCode)."
                return
            }

            let release = try JSONDecoder().decode(Release.self, from: data)
            let build = buildNumber(from: release.tag_name)

            latestBuild = build
            releaseURL = release.html_url
            notes = release.body ?? ""
            errorMessage = nil
            lastChecked = Date()

            let defaults = UserDefaults.standard
            if let build {
                defaults.set(build, forKey: buildKey)
            }
            defaults.set(release.html_url, forKey: urlKey)
            defaults.set(notes, forKey: notesKey)
            defaults.set(Date().timeIntervalSince1970, forKey: checkedKey)
        } catch {
            errorMessage = "Non riesco a leggere le release: \(error.localizedDescription)"
        }
    }

    /// "ipa-build-33" diventa 33.
    private func buildNumber(from tag: String) -> Int? {
        let tail = tag.split(separator: "-").last.map(String.init) ?? tag
        return Int(tail)
    }

    private struct Release: Decodable {
        let tag_name: String
        let html_url: String
        let body: String?
    }
}
