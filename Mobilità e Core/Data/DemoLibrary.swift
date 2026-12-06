//
//  DemoLibrary.swift
//  Mobilità e Core
//
//  La banca dati libera wger.de (CC BY-SA 4): immagini e video delle esecuzioni.
//

import Foundation
import Observation

/// Una dimostrazione trovata online: immagine, video e chi l'ha fatta.
struct RemoteDemo: Codable, Identifiable, Hashable {
    let id: Int
    let name: String
    let imageURL: String
    let videoURL: String
    let license: String
    let author: String

    var image: URL? { URL(string: imageURL) }
    var video: URL? { URL(string: videoURL) }
    var page: URL? { URL(string: "https://wger.de/it/exercise/\(id)/view") }

    /// L'attribuzione richiesta dalla licenza: fonte, licenza e autore.
    var credit: String {
        "wger.de · \(license)\(author.isEmpty ? "" : " · \(author)")"
    }
}

/// Scarica una volta sola il catalogo libero e cerca la dimostrazione per nome.
@MainActor
@Observable
final class DemoLibrary {
    static let shared = DemoLibrary()

    private(set) var isDownloading = false
    private(set) var progress = 0.0
    private(set) var errorMessage: String?
    private(set) var updatedAt: Date?

    private var catalog: [RemoteDemo] = []
    private let cacheURL: URL

    private static let pageSize = 100
    private static let pageLimit = 60

    /// Le lingue del catalogo che si provano, in ordine: prima l'italiano (13),
    /// poi l'inglese (2). Prima si cercava nell'inglese (2) e i nomi italiani
    /// non trovavano quasi mai la loro dimostrazione.
    private static let languages = [13, 2]

    private init() {
        let folder = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        cacheURL = folder.appendingPathComponent("Dimostrazioni.json")
        load()
    }

    // MARK: - Ricerca

    /// La dimostrazione con quel nome, se il catalogo salvato la contiene.
    func match(_ query: String) -> RemoteDemo? {
        match(query, in: catalog)
    }

    private func match(_ query: String, in items: [RemoteDemo]) -> RemoteDemo? {
        let needle = Self.normalize(query)
        guard !needle.isEmpty else { return nil }

        if let exact = items.first(where: { Self.normalize($0.name) == needle }) {
            return exact
        }

        let words = needle.split(separator: " ").filter { $0.count > 2 }
        guard !words.isEmpty else { return nil }

        return items.first { demo in
            let haystack = Self.normalize(demo.name)
            return words.allSatisfy { haystack.contains($0) }
        }
    }

    /// Cerca la dimostrazione pagina per pagina e si ferma alla prima che trova:
    /// prima nel catalogo italiano, poi in quello inglese.
    func find(_ query: String) async -> RemoteDemo? {
        if let cached = match(query) { return cached }

        isDownloading = true
        progress = 0
        errorMessage = nil
        defer { isDownloading = false }

        for language in Self.languages {
            if let found = await search(query, language: language) {
                return found
            }
        }

        return nil
    }

    /// Cerca in una lingua, pagina per pagina, e si ferma alla prima che trova,
    /// così non scarica tutto il catalogo se non serve.
    private func search(_ query: String, language: Int) async -> RemoteDemo? {
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase

        var address: String? = "https://wger.de/api/v2/exerciseinfo/?format=json&language=\(language)&limit=\(Self.pageSize)"
        var total = 0
        var page = 0
        var items: [RemoteDemo] = []

        while let current = address, page < Self.pageLimit {
            guard
                let url = URL(string: current),
                let (data, _) = try? await URLSession.shared.data(from: url),
                let decoded = try? decoder.decode(Page.self, from: data)
            else {
                errorMessage = "Non riesco a scaricare le dimostrazioni: riprova tra poco."
                return nil
            }

            total = max(total, decoded.count ?? 0)
            let pageItems = decoded.results.compactMap { Self.demo(from: $0) }
            items.append(contentsOf: pageItems)

            if total > 0 {
                progress = min(0.99, Double(items.count) / Double(total))
            }

            if let found = match(query, in: pageItems) {
                merge(items)
                return found
            }

            address = decoded.next
            page += 1
        }

        merge(items)
        return nil
    }

    /// Tiene le dimostrazioni trovate, senza doppioni, per le ricerche dopo.
    private func merge(_ items: [RemoteDemo]) {
        var seen = Set(catalog.map(\.id))

        for item in items where seen.insert(item.id).inserted {
            catalog.append(item)
        }

        updatedAt = Date()
        save()
    }

    /// Scarica il catalogo la prima volta, poi lo rinnova una volta al mese.
    func refreshIfNeeded() async {
        if !catalog.isEmpty, let updatedAt, Date().timeIntervalSince(updatedAt) < 30 * 24 * 3600 {
            return
        }
        await refresh()
    }

    // MARK: - Catalogo

    func refresh() async {
        guard !isDownloading else { return }

        isDownloading = true
        progress = 0
        errorMessage = nil
        defer { isDownloading = false }

        var items: [RemoteDemo] = []

        for language in Self.languages {
            items.append(contentsOf: await download(language: language))
        }

        catalog = items
        updatedAt = Date()
        save()

        if items.isEmpty {
            errorMessage = "La banca dati non ha risposto: riprova tra poco."
        }
    }

    /// Cerca la dimostrazione di tutti i nomi in una volta: è il giro che
    /// riempie la libreria, prima in italiano e poi in inglese.
    func matches(for names: [String]) async -> [String: RemoteDemo] {
        guard !isDownloading else { return [:] }

        var found: [String: RemoteDemo] = [:]
        var downloaded: [RemoteDemo] = []

        for language in Self.languages {
            let items = await download(language: language)
            downloaded.append(contentsOf: items)

            for name in names where found[name] == nil {
                if let demo = match(name, in: items) {
                    found[name] = demo
                }
            }

            if found.count == names.count { break }
        }

        merge(downloaded)
        return found
    }

    /// Scarica il catalogo di una lingua, pagina per pagina.
    func download(language: Int) async -> [RemoteDemo] {
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase

        var items: [RemoteDemo] = []
        var address: String? = "https://wger.de/api/v2/exerciseinfo/?format=json&language=\(language)&limit=\(Self.pageSize)"
        var total = 0
        var page = 0

        while let current = address, page < Self.pageLimit {
            guard let url = URL(string: current) else { break }

            do {
                let (data, _) = try await URLSession.shared.data(from: url)
                let decoded = try decoder.decode(Page.self, from: data)

                total = max(total, decoded.count ?? 0)
                items.append(contentsOf: decoded.results.compactMap { Self.demo(from: $0) })

                if total > 0 {
                    progress = min(0.99, Double(items.count) / Double(total))
                }

                address = decoded.next
                page += 1
            } catch {
                errorMessage = "Non riesco a scaricare le dimostrazioni: \(error.localizedDescription)"
                return items
            }
        }

        return items
    }

    private func load() {
        guard
            let data = try? Data(contentsOf: cacheURL),
            let stored = try? JSONDecoder().decode(Cache.self, from: data)
        else { return }

        catalog = stored.demos
        updatedAt = stored.updatedAt
    }

    private func save() {
        guard let data = try? JSONEncoder().encode(Cache(demos: catalog, updatedAt: updatedAt)) else { return }
        try? data.write(to: cacheURL, options: .atomic)

        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        var url = cacheURL
        try? url.setResourceValues(values)
    }

    private struct Cache: Codable {
        let demos: [RemoteDemo]
        let updatedAt: Date?
    }

    // MARK: - Formato

    private struct Page: Decodable {
        let count: Int?
        let next: String?
        let results: [Item]
    }

    private struct Item: Decodable {
        let id: Int
        let license: License?
        let licenseAuthor: String?
        let images: [Image]?
        let videos: [Video]?
        let translations: [Translation]?
    }

    private struct License: Decodable {
        let shortName: String
    }

    private struct Image: Decodable {
        let image: String
        let isMain: Bool?
    }

    private struct Video: Decodable {
        let video: String
    }

    private struct Translation: Decodable {
        let name: String
        let language: Int
    }

    private static func normalize(_ text: String) -> String {
        text
            .folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "it_IT"))
            .components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { !$0.isEmpty }
            .joined(separator: " ")
    }

    /// Trasforma una voce del catalogo nella dimostrazione da mostrare.
    private static func demo(from item: Item) -> RemoteDemo? {
        guard
            let translation = item.translations?.first(where: { $0.language == 2 })
                ?? item.translations?.first
        else { return nil }

        let picture = (item.images?.first { $0.isMain == true } ?? item.images?.first)?.image ?? ""
        let film = item.videos?.first?.video ?? ""
        guard !picture.isEmpty || !film.isEmpty else { return nil }

        return RemoteDemo(
            id: item.id,
            name: translation.name,
            imageURL: picture,
            videoURL: film,
            license: item.license?.shortName ?? "CC BY-SA",
            author: item.licenseAuthor ?? ""
        )
    }
}
