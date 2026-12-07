//
//  MovementScreenHistory.swift
//  Mobilità e Core
//
//  I punteggi delle valutazioni passate, per il ri-test ogni quattro settimane.
//

import Foundation

/// Una valutazione fatta: la data e i cinque punteggi.
struct MovementScreenRecord: Codable, Identifiable, Hashable {
    var date: Date
    var scores: [Int]

    var id: Double { date.timeIntervalSince1970 }

    var score: Int {
        MovementScreen.score(scores)
    }
}

/// Lo storico delle valutazioni, salvato sul dispositivo: serve per il ri-test e
/// per vedere se il punteggio sale. Restano le ultime otto.
enum MovementScreenHistory {
    static let key = "movementScreenHistory"
    private static let limit = 8

    static func load() -> [MovementScreenRecord] {
        guard
            let data = UserDefaults.standard.data(forKey: key),
            let records = try? JSONDecoder().decode([MovementScreenRecord].self, from: data)
        else { return [] }

        return records
    }

    static func save(_ records: [MovementScreenRecord]) {
        guard let data = try? JSONEncoder().encode(Array(records.suffix(limit))) else { return }
        UserDefaults.standard.set(data, forKey: key)
    }

    /// Aggiunge una valutazione completa: se oggi c'è già, la sostituisce.
    static func record(_ scores: [Int], date: Date = Date()) {
        guard MovementScreen.isComplete(scores) else { return }

        var records = load()
        let record = MovementScreenRecord(date: date, scores: scores)

        if let last = records.last, Calendar.current.isDate(last.date, inSameDayAs: date) {
            records[records.count - 1] = record
        } else {
            records.append(record)
        }

        save(records)
    }

    /// La valutazione prima di quella di oggi: è quella di quattro settimane fa.
    static func previous() -> MovementScreenRecord? {
        let records = load()
        guard records.count >= 2 else { return nil }
        return records[records.count - 2]
    }

    /// "7 punti in più rispetto a quattro settimane fa", oppure nil senza prima.
    static func changeText(from previous: MovementScreenRecord, to scores: [Int]) -> String? {
        let before = previous.score
        guard before > 0 else { return nil }

        let change = MovementScreen.score(scores) - before

        switch change {
        case 0: return "Come quattro settimane fa (\(before) su 100)"
        case let value where value > 0:
            return "\(value) punti in più rispetto a quattro settimane fa"
        default:
            return "\(abs(change)) punti in meno rispetto a quattro settimane fa"
        }
    }

    static func clear() {
        UserDefaults.standard.removeObject(forKey: key)
    }
}
