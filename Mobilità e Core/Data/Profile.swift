//
//  Profile.swift
//  Mobilità e Core
//

import Foundation

/// Quanto è esperto chi si allena: cambia serie ed esercizi della settimana.
enum ExperienceLevel: String, Codable, CaseIterable, Identifiable, Hashable {
    case principiante, intermedio, avanzato

    var id: String { rawValue }

    var title: String {
        switch self {
        case .principiante: return "Principiante"
        case .intermedio: return "Intermedio"
        case .avanzato: return "Avanzato"
        }
    }

    var detail: String {
        switch self {
        case .principiante: return "Un esercizio e una serie in meno: prima la tecnica."
        case .intermedio: return "Serie ed esercizi seguono la durata della seduta."
        case .avanzato: return "Un esercizio e una serie in più, se i minuti lo permettono."
        }
    }

    /// Serie in più o in meno rispetto a quelle che dà la durata.
    var extraSet: Int {
        switch self {
        case .principiante: return -1
        case .intermedio: return 0
        case .avanzato: return 1
        }
    }

    /// Esercizi in più o in meno rispetto a quelli che dà la durata.
    var extraWork: Int {
        switch self {
        case .principiante: return -1
        case .intermedio: return 0
        case .avanzato: return 1
        }
    }
}

/// Chi si allena: dati personali e fisiologici e infortuni che guidano generatore,
/// schede predefinite e consigli. Restano nelle preferenze di questo iPhone.
struct Profile: Codable, Equatable {
    var age: Int
    var heightCm: Int
    var weightKg: Double
    var level: ExperienceLevel
    var sessionsPerWeek: Int
    var minutesPerSession: Int
    var goal: TrainingGoal
    /// Distretti da proteggere: infortuni, fastidi o zone appena tornate.
    var limitations: [MuscleDistrict]
    /// Vero quando i consigli possono usare i dati di Apple Salute.
    var usesHealth: Bool

    static let storageKey = "personalProfile"

    /// Dice che il primo avvio guidato è stato fatto.
    static let onboardingKey = "didCompleteOnboarding"

    static let standard = Profile(
        age: 35,
        heightCm: 175,
        weightKg: 70,
        level: .intermedio,
        sessionsPerWeek: 3,
        minutesPerSession: 20,
        goal: .mobilita,
        limitations: [],
        usesHealth: true
    )

    /// I distretti da proteggere, per i confronti.
    var limitationsSet: Set<MuscleDistrict> {
        Set(limitations)
    }

    /// "Anche, Ginocchia": i distretti da proteggere in ordine.
    var limitationsText: String {
        MuscleDistrict.allCases
            .filter { limitationsSet.contains($0) }
            .map(\.title)
            .joined(separator: ", ")
    }

    /// Vero quando la scheda lavora su un distretto da proteggere.
    func loadsLimitations(_ workout: Workout) -> Bool {
        guard !limitations.isEmpty else { return false }
        return workout.blocks.contains { limitationsSet.contains($0.district) }
    }

    /// Vero quando l'esercizio lavora su un distretto da proteggere.
    func loadsLimitations(_ exercise: Exercise) -> Bool {
        guard !limitations.isEmpty else { return false }
        return limitationsSet.contains(exercise.district)
    }

    /// I distretti da proteggere: i tuoi limiti e quello indicato dal
    /// fisioterapista, che conta come una zona da non caricare.
    var protectedDistricts: Set<MuscleDistrict> {
        var districts = limitationsSet

        if let district = ClinicalPlan.load()?.district {
            districts.insert(district)
        }

        return districts
    }

    /// La durata del profilo, portata alle scelte del generatore.
    static func clampedMinutes(_ minutes: Int) -> Int {
        let options = ProgramGenerator.minuteOptions
        guard !options.isEmpty else { return minutes }
        return options.min(by: { abs($0 - minutes) < abs($1 - minutes) }) ?? minutes
    }

    static func load() -> Profile {
        guard
            let data = UserDefaults.standard.data(forKey: storageKey),
            let stored = try? JSONDecoder().decode(Profile.self, from: data)
        else { return standard }
        return stored
    }

    func save() {
        guard let data = try? JSONEncoder().encode(self) else { return }
        UserDefaults.standard.set(data, forKey: Profile.storageKey)
    }
}
