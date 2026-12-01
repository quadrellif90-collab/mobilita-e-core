//
//  BodyMeasurement.swift
//  Mobilità e Core
//

import Foundation
import SwiftData

/// Una rilevazione delle misure del corpo, una per mese.
@Model
final class BodyMeasurement {
    var uid: UUID = UUID()
    var monthStart: Date = Date()
    var weightKg: Double = 0
    var waistCm: Double = 0
    var chestCm: Double = 0
    var thighCm: Double = 0
    var updatedAt: Date = Date()

    init(
        uid: UUID = UUID(),
        monthStart: Date,
        weightKg: Double,
        waistCm: Double,
        chestCm: Double,
        thighCm: Double
    ) {
        self.uid = uid
        self.monthStart = monthStart
        self.weightKg = Swift.max(0, weightKg)
        self.waistCm = Swift.max(0, waistCm)
        self.chestCm = Swift.max(0, chestCm)
        self.thighCm = Swift.max(0, thighCm)
        self.updatedAt = Date()
    }
}

/// Le circonferenze registrate: vita, torace e coscia.
enum BodyMeasureField: String, CaseIterable, Identifiable {
    case waist, chest, thigh

    var id: String { rawValue }

    var title: String {
        switch self {
        case .waist: return "Vita"
        case .chest: return "Torace"
        case .thigh: return "Coscia"
        }
    }

    func value(in measurement: BodyMeasurement) -> Double {
        switch self {
        case .waist: return measurement.waistCm
        case .chest: return measurement.chestCm
        case .thigh: return measurement.thighCm
        }
    }
}
