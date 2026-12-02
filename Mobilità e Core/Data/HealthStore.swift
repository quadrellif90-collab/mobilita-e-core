//
//  HealthStore.swift
//  Mobilità e Core
//

import Foundation
import HealthKit
import Observation

private let healthRequestedKey = "healthReadRequested"

/// Quello che l'app legge da Apple Salute.
struct HealthMetrics {
    var restingHeartRate: Double?
    var hrv: Double?
    var sleepHours: Double?
    var workoutMinutes: Double?
    var bodyMassKg: Double?
    var updatedAt: Date?

    var hasData: Bool {
        restingHeartRate != nil || hrv != nil || sleepHours != nil || workoutMinutes != nil
    }
}

/// Lettura di Apple Salute e scrittura delle sessioni come allenamenti, senza server.
@Observable
final class HealthStore {
    static let shared = HealthStore()

    /// Nella variante per il sideload Apple Salute non è collegata.
    let isAvailable: Bool = {
#if SIDELOAD
        return false
#else
        return HKHealthStore.isHealthDataAvailable()
#endif
    }()

    private let store = HKHealthStore()

    private(set) var isRequested = UserDefaults.standard.bool(forKey: healthRequestedKey)
    private(set) var isLoading = false
    private(set) var metrics = HealthMetrics()
    private(set) var errorMessage: String?

    private init() { }

    private var readTypes: Set<HKObjectType> {
        var types = Set<HKObjectType>()

        if let resting = HKQuantityType.quantityType(forIdentifier: .restingHeartRate) {
            types.insert(resting)
        }
        if let hrv = HKQuantityType.quantityType(forIdentifier: .heartRateVariabilitySDNN) {
            types.insert(hrv)
        }
        if let sleep = HKObjectType.categoryType(forIdentifier: .sleepAnalysis) {
            types.insert(sleep)
        }
        if let weight = HKQuantityType.quantityType(forIdentifier: .bodyMass) {
            types.insert(weight)
        }
        types.insert(HKObjectType.workoutType())

        return types
    }

    /// Tipi che l'app scrive: le sessioni come allenamenti e il respiro guidato.
    private var shareTypes: Set<HKSampleType> {
        var types: Set<HKSampleType> = [HKObjectType.workoutType()]

        if let mindful = HKObjectType.categoryType(forIdentifier: .mindfulSession) {
            types.insert(mindful)
        }

        return types
    }

    /// Vero quando l'utente ha dato il permesso di scrivere gli allenamenti.
    var canSaveWorkouts: Bool {
        isAvailable
            && store.authorizationStatus(for: HKObjectType.workoutType()) == .sharingAuthorized
    }

    /// Chiede il permesso di lettura e di scrittura e legge subito i dati.
    func requestAuthorization() async {
        guard isAvailable else {
            errorMessage = "Apple Salute non è disponibile su questo dispositivo."
            return
        }

        do {
            try await store.requestAuthorization(toShare: shareTypes, read: readTypes)
            UserDefaults.standard.set(true, forKey: healthRequestedKey)
            isRequested = true
            errorMessage = nil
            await refresh()
        } catch {
            errorMessage = "Non riesco ad accedere ad Apple Salute: \(error.localizedDescription)"
        }
    }

    /// Rilegge i dati di oggi.
    func refresh() async {
        guard isAvailable else { return }

        isLoading = true
        defer { isLoading = false }

        var reading = HealthMetrics()
        reading.restingHeartRate = await latestQuantity(
            .restingHeartRate,
            unit: HKUnit.count().unitDivided(by: .minute())
        )
        reading.hrv = await latestQuantity(
            .heartRateVariabilitySDNN,
            unit: HKUnit.secondUnit(with: .milli)
        )
        reading.sleepHours = await sleepHours()
        reading.workoutMinutes = await workoutMinutes()
        reading.bodyMassKg = await latestQuantity(
            .bodyMass,
            unit: HKUnit.gramUnit(with: .kilo)
        )
        reading.updatedAt = Date()

        metrics = reading
    }

    // MARK: - Scrittura

    /// Scrive la sessione in Apple Salute come allenamento, così gli anelli si chiudono.
    @discardableResult
    func save(_ session: WorkoutSession) async -> Bool {
        guard isAvailable, canSaveWorkouts else { return false }

        let configuration = HKWorkoutConfiguration()
        configuration.activityType = .functionalStrengthTraining
        configuration.locationType = .indoor

        let builder = HKWorkoutBuilder(healthStore: store, configuration: configuration, device: .local())

        do {
            try await builder.beginCollection(at: session.startedAt)
            try await builder.addMetadata(metadata(for: session))
            try await builder.endCollection(at: session.endedAt)
            _ = try await builder.finishWorkout()
            errorMessage = nil
            return true
        } catch {
            errorMessage = "Non riesco a scrivere l'allenamento in Salute: \(error.localizedDescription)"
            return false
        }
    }

    /// Scrive il respiro guidato in Salute come minuti di consapevolezza.
    @discardableResult
    func saveMindfulSession(startedAt: Date, endedAt: Date) async -> Bool {
        guard isAvailable else { return false }
        guard let type = HKObjectType.categoryType(forIdentifier: .mindfulSession) else { return false }
        guard endedAt > startedAt else { return false }

        let sample = HKCategorySample(
            type: type,
            value: HKCategoryValue.notApplicable.rawValue,
            start: startedAt,
            end: endedAt
        )

        do {
            try await store.save(sample)
            errorMessage = nil
            return true
        } catch {
            errorMessage = "Non riesco a scrivere il respiro in Salute: \(error.localizedDescription)"
            return false
        }
    }

    private func metadata(for session: WorkoutSession) -> [String: Any] {
        var metadata: [String: Any] = [
            HKMetadataKeyWorkoutBrandName: "Mobilità e Core",
            "Scheda": session.workoutTitle,
            "Serie": session.completedSets,
            "Ripetizioni": session.completedReps
        ]

        if let district = MuscleDistrict(rawValue: session.focusDistrictRaw) {
            metadata["Distretto"] = district.title
        }

        let note = session.note.trimmingCharacters(in: .whitespacesAndNewlines)
        if !note.isEmpty {
            metadata["Note"] = note
        }

        return metadata
    }

    // MARK: - Letture

    private func latestQuantity(_ identifier: HKQuantityTypeIdentifier, unit: HKUnit) async -> Double? {
        guard let type = HKQuantityType.quantityType(forIdentifier: identifier) else { return nil }

        let end = Date()
        let start = Calendar.current.date(byAdding: .day, value: -7, to: end) ?? end
        let predicate = HKQuery.predicateForSamples(withStart: start, end: end, options: .strictStartDate)
        let sort = [NSSortDescriptor(key: HKSampleSortIdentifierEndDate, ascending: false)]

        return await withCheckedContinuation { continuation in
            let query = HKSampleQuery(
                sampleType: type,
                predicate: predicate,
                limit: 1,
                sortDescriptors: sort
            ) { _, samples, _ in
                let value = (samples?.first as? HKQuantitySample)?.quantity.doubleValue(for: unit)
                continuation.resume(returning: value)
            }
            store.execute(query)
        }
    }

    private func sleepHours() async -> Double? {
        guard let type = HKObjectType.categoryType(forIdentifier: .sleepAnalysis) else { return nil }

        let end = Date()
        let start = Calendar.current.date(byAdding: .hour, value: -20, to: end) ?? end
        let predicate = HKQuery.predicateForSamples(withStart: start, end: end, options: .strictStartDate)

        return await withCheckedContinuation { continuation in
            let query = HKSampleQuery(
                sampleType: type,
                predicate: predicate,
                limit: HKObjectQueryNoLimit,
                sortDescriptors: nil
            ) { _, samples, _ in
                let asleep: Set<Int> = [
                    HKCategoryValueSleepAnalysis.asleepUnspecified.rawValue,
                    HKCategoryValueSleepAnalysis.asleepCore.rawValue,
                    HKCategoryValueSleepAnalysis.asleepDeep.rawValue,
                    HKCategoryValueSleepAnalysis.asleepREM.rawValue
                ]

                let seconds = (samples as? [HKCategorySample])?
                    .filter { asleep.contains($0.value) }
                    .reduce(0.0) { $0 + $1.endDate.timeIntervalSince($1.startDate) } ?? 0

                continuation.resume(returning: seconds > 0 ? seconds / 3600 : nil)
            }
            store.execute(query)
        }
    }

    private func workoutMinutes() async -> Double? {
        let type = HKObjectType.workoutType()

        let end = Date()
        let start = Calendar.current.date(byAdding: .day, value: -7, to: end) ?? end
        let predicate = HKQuery.predicateForSamples(withStart: start, end: end, options: .strictStartDate)

        return await withCheckedContinuation { continuation in
            let query = HKSampleQuery(
                sampleType: type,
                predicate: predicate,
                limit: HKObjectQueryNoLimit,
                sortDescriptors: nil
            ) { _, samples, _ in
                let seconds = (samples as? [HKWorkout])?
                    .reduce(0.0) { $0 + $1.duration } ?? 0
                continuation.resume(returning: seconds > 0 ? seconds / 60 : nil)
            }
            store.execute(query)
        }
    }
}
