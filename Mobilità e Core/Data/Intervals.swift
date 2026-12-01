//
//  Intervals.swift
//  Mobilità e Core
//

import Foundation
import Observation

/// Quello che Intervals.icu sa di una giornata.
struct IntervalsWellness {
    let date: Date?
    let hrv: Double?
    let restingHeartRate: Double?
    let sleepHours: Double?
    /// Forma (CTL) del giorno.
    let fitness: Double?
    /// Fatica (ATL) del giorno.
    let fatigue: Double?
}

/// Lettura di Intervals.icu, che importa le attività di Strava e Garmin.
@Observable
final class IntervalsService {
    static let shared = IntervalsService()

    private static let baseURL = "https://intervals.icu/api/v1"

    private(set) var isLoading = false
    private(set) var latest: IntervalsWellness?
    private(set) var errorMessage: String?
    private(set) var lastRead: Date?

    private init() { }

    /// Chiave API personale, creata sul sito di Intervals.
    var apiKey: String? {
        ApiKeyManager.shared.get(key: "INTERVALS_API_KEY")
    }

    /// Identificativo dell'atleta; 0 vale per chi possiede la chiave.
    var athleteID: String {
        let stored = ApiKeyManager.shared.get(key: "INTERVALS_ATHLETE_ID") ?? ""
        let trimmed = stored.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? "0" : trimmed
    }

    var isConfigured: Bool {
        guard let key = apiKey else { return false }
        return !key.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    /// Rilegge gli ultimi giorni di benessere da Intervals.
    func refresh() async {
        guard let key = apiKey, !key.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            latest = nil
            errorMessage = nil
            return
        }

        isLoading = true
        defer { isLoading = false }

        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"

        let newest = formatter.string(from: Date())
        let oldest = formatter.string(
            from: Calendar.current.date(byAdding: .day, value: -7, to: Date()) ?? Date()
        )

        let path = "\(Self.baseURL)/athlete/\(athleteID)/wellness?oldest=\(oldest)&newest=\(newest)"
        guard let url = URL(string: path) else {
            errorMessage = "Indirizzo di Intervals non valido."
            return
        }

        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        let credentials = "API_KEY:\(key)"
        request.setValue(
            "Basic \(Data(credentials.utf8).base64EncodedString())",
            forHTTPHeaderField: "Authorization"
        )

        do {
            let (data, response) = try await URLSession.shared.data(for: request)

            guard let http = response as? HTTPURLResponse else {
                errorMessage = "Risposta di Intervals non valida."
                return
            }

            guard (200..<300).contains(http.statusCode) else {
                if http.statusCode == 401 || http.statusCode == 403 {
                    errorMessage = "La chiave di Intervals non è valida: controllala sul sito."
                } else {
                    errorMessage = "Intervals ha risposto \(http.statusCode)."
                }
                latest = nil
                return
            }

            let items = try JSONDecoder().decode([WellnessPayload].self, from: data)
            let ordered = items.sorted { ($0.id ?? "") < ($1.id ?? "") }

            latest = ordered.last?.value
            lastRead = Date()
            errorMessage = nil
        } catch {
            errorMessage = "Non riesco a leggere Intervals: \(error.localizedDescription)"
        }
    }
}

private struct WellnessPayload: Decodable {
    let id: String?
    let hrv: Double?
    let restingHR: Double?
    let sleepSecs: Double?
    let ctl: Double?
    let atl: Double?

    var value: IntervalsWellness {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        let date = id.flatMap { formatter.date(from: $0) }

        return IntervalsWellness(
            date: date,
            hrv: hrv,
            restingHeartRate: restingHR,
            sleepHours: sleepSecs.map { $0 / 3600 },
            fitness: ctl,
            fatigue: atl
        )
    }
}
