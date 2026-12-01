//
//  WeeklyProgram.swift
//  Mobilità e Core
//

import Foundation

enum ProgramDay: Int, CaseIterable, Identifiable {
    case lunedi, martedi, mercoledi, giovedi, venerdi, sabato, domenica

    var id: Int { rawValue }

    var name: String {
        switch self {
        case .lunedi: return "Lunedì"
        case .martedi: return "Martedì"
        case .mercoledi: return "Mercoledì"
        case .giovedi: return "Giovedì"
        case .venerdi: return "Venerdì"
        case .sabato: return "Sabato"
        case .domenica: return "Domenica"
        }
    }
}

/// Programma settimanale delle schede, salvato sul dispositivo.
enum WeeklyProgram {
    private static let key = "weeklyProgram"

    /// Giorno della settimana con lunedì a 0, da 0 a 6.
    static func todayIndex() -> Int {
        let weekday = Calendar.current.component(.weekday, from: Date())
        return weekday == 1 ? 6 : weekday - 2
    }

    static func load() -> [Int: UUID] {
        guard
            let data = UserDefaults.standard.data(forKey: key),
            let raw = try? JSONDecoder().decode([String: String].self, from: data)
        else { return [:] }

        var program: [Int: UUID] = [:]
        for (day, value) in raw {
            guard let index = Int(day), let uid = UUID(uuidString: value) else { continue }
            program[index] = uid
        }
        return program
    }

    static func save(_ program: [Int: UUID]) {
        var raw: [String: String] = [:]
        for (day, uid) in program {
            raw["\(day)"] = uid.uuidString
        }

        guard let data = try? JSONEncoder().encode(raw) else { return }
        UserDefaults.standard.set(data, forKey: key)
    }

    static func clear() {
        UserDefaults.standard.removeObject(forKey: key)
    }
}
