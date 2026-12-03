//
//  ProfileView.swift
//  Mobilità e Core
//

import SwiftData
import SwiftUI

/// I dati della persona, collegati al generatore della settimana, alle schede
/// predefinite e ai consigli.
struct ProfileView: View {
    @Query(sort: \WorkoutSession.startedAt, order: .reverse) private var sessions: [WorkoutSession]
    @Query private var workouts: [Workout]
    @Query(sort: \BodyMeasurement.monthStart, order: .reverse) private var measurements: [BodyMeasurement]

    private let health = HealthStore.shared

    @State private var profile = Profile.load()
    @State private var showPicker = false
    @State private var limitationSpots: Set<MuscleSpot> = []

    var body: some View {
        Form {
            personalSection
            clinicalSection
            trainingSection
            limitationsSection
            healthSection
            adviceSection
        }
        .navigationTitle("Profilo")
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: profile) { _, value in
            value.save()
        }
        .sheet(isPresented: $showPicker) {
            NavigationStack {
                BodyZonePicker(
                    selection: limitationSetBinding,
                    spots: limitationSpotBinding,
                    tint: Palette.rose,
                    title: "Zone da proteggere"
                )
            }
        }
        .task {
            if health.isRequested {
                await health.refresh()
            }
        }
    }

    // MARK: - Chi sei

    private var personalSection: some View {
        Section {
            Stepper(value: $profile.age, in: 14...90) {
                row("Età", "\(profile.age) anni")
            }

            Stepper(value: $profile.heightCm, in: 140...210) {
                row("Altezza", "\(profile.heightCm) cm")
            }

            Stepper(value: $profile.weightKg, in: 40...150, step: 0.5) {
                row("Peso", "\(BlockPlan.formattedWeight(profile.weightKg)) kg")
            }
        } header: {
            Text("Chi sei")
        } footer: {
            Text("Età, altezza e peso restano su questo iPhone: servono ai consigli e a leggere il carico, e non vanno a nessun server.")
        }
    }

    // MARK: - Allenamento

    /// Le indicazioni del fisioterapista, collegate al generatore.
    private var clinicalSection: some View {
        Section {
            NavigationLink {
                ClinicalPlanView()
            } label: {
                row("Indicazioni del fisioterapista", clinicalSummary)
            }
        } header: {
            Text("Terapia")
        } footer: {
            Text("Zona, fastidio e movimenti indicati dal fisioterapista: il generatore evita la zona, mette avanti i movimenti da fare e salta gli esercizi che fanno solo quelli da evitare.")
        }
    }

    private var clinicalSummary: String {
        ClinicalPlan.load()?.summary ?? "Nessuna indicazione"
    }

    private var trainingSection: some View {
        Section {
            Picker("Esperienza", selection: $profile.level) {
                ForEach(ExperienceLevel.allCases) { level in
                    Text(level.title).tag(level)
                }
            }

            Stepper(value: $profile.sessionsPerWeek, in: 2...5) {
                row("Giorni a settimana", "\(profile.sessionsPerWeek)")
            }

            Picker("Minuti per seduta", selection: $profile.minutesPerSession) {
                ForEach(ProgramGenerator.minuteOptions, id: \.self) { value in
                    Text("\(value) min").tag(value)
                }
            }

            Picker("Obiettivo", selection: $profile.goal) {
                ForEach(TrainingGoal.allCases) { item in
                    Text(item.title).tag(item)
                }
            }

            Text(profile.level.detail)
                .font(.footnote)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        } header: {
            Text("Allenamento")
        } footer: {
            Text("Il generatore della settimana parte da qui: giorni, minuti, obiettivo e serie seguono il profilo. Nel generatore puoi cambiarli prima di comporre la settimana.")
        }
    }

    // MARK: - Infortuni e limiti

    private var limitationsSection: some View {
        Section {
            Button {
                showPicker = true
            } label: {
                HStack(spacing: 10) {
                    IconBadge(symbol: "figure.stand", tint: Palette.rose, size: 30)

                    VStack(alignment: .leading, spacing: 2) {
                        Text("Scegli sulla figura")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.primary)
                        Text(limitationsFigureText)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    Spacer(minLength: 0)

                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.tertiary)
                }
            }
            .buttonStyle(.plain)

            FlowLayout(spacing: 8) {
                ForEach(MuscleDistrict.allCases.filter { $0 != .fullBody }) { district in
                    FilterChip(
                        text: district.title,
                        isSelected: profile.limitationsSet.contains(district),
                        tint: Palette.rose
                    ) {
                        toggle(district)
                    }
                }
            }
            .padding(.vertical, 4)

            Text(
                profile.limitations.isEmpty
                    ? "Nessun distretto da proteggere."
                    : "Da proteggere: \(profile.limitationsText)"
            )
            .font(.footnote)
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
        } header: {
            Text("Infortuni e limiti")
        } footer: {
            Text("Gli esercizi che lavorano questi distretti restano fuori dalla settimana generata, tranne la mobilità dolce, e la prossima seduta consigliata li evita. Sulla figura puoi scegliere anche i piccoli muscoli, che tengono protetto il loro distretto. In caso di dolore forte senti un professionista.")
        }
    }

    private func toggle(_ district: MuscleDistrict) {
        if let index = profile.limitations.firstIndex(of: district) {
            profile.limitations.remove(at: index)
        } else {
            profile.limitations.append(district)
        }
    }

    /// "Nessuna zona: tocca il corpo", oppure le zone da proteggere.
    private var limitationsFigureText: String {
        profile.limitations.isEmpty
            ? "Nessuna zona: tocca il corpo per sceglierla"
            : "Da proteggere: \(profile.limitationsText)"
    }

    private var limitationSetBinding: Binding<Set<MuscleDistrict>> {
        Binding(
            get: { profile.limitationsSet },
            set: { districts in
                profile.limitations = MuscleDistrict.allCases
                    .filter { $0 != .fullBody && districts.contains($0) }
            }
        )
    }

    private var limitationSpotBinding: Binding<Set<MuscleSpot>> {
        Binding(
            get: { limitationSpots },
            set: { limitationSpots = $0 }
        )
    }

    // MARK: - Dati fisiologici

    private var healthSection: some View {
        Section {
            Toggle("Usa Apple Salute nei consigli", isOn: $profile.usesHealth)

            if profile.usesHealth {
                row("Battito a riposo", restingText)
                row("Variabilità", hrvText)
                row("Sonno", sleepText)
                row("Allenamenti", workoutsText)

                if let weight = healthMetrics.bodyMassKg, abs(weight - profile.weightKg) >= 0.1 {
                    Button {
                        profile.weightKg = weight
                    } label: {
                        Label(
                            "Usa il peso di Salute: \(BlockPlan.formattedWeight(weight)) kg",
                            systemImage: "scalemass"
                        )
                        .font(.subheadline.weight(.semibold))
                    }
                }
            }

            if !health.isAvailable {
                Text("Apple Salute non è disponibile su questo dispositivo.")
                    .font(.footnote)
                    .foregroundStyle(Palette.orange)
            } else if !health.isRequested {
                Button {
                    Task { await health.requestAuthorization() }
                } label: {
                    Label("Collega Apple Salute", systemImage: "heart")
                }
            } else {
                Button {
                    Task { await health.refresh() }
                } label: {
                    Label("Aggiorna i dati di oggi", systemImage: "arrow.clockwise")
                }
                .disabled(health.isLoading)
            }

            if let latest = measurements.first {
                row(
                    "Ultime misure",
                    "\(BlockPlan.formattedWeight(latest.weightKg)) kg · vita \(BlockPlan.formattedWeight(latest.waistCm)) cm"
                )
            }
        } header: {
            Text("Dati fisiologici")
        } footer: {
            Text("Sonno, variabilità e battito si leggono da Apple Salute sul telefono e non passano da nessun server; i consigli li usano solo con l'interruttore acceso.")
        }
    }

    private var healthMetrics: HealthMetrics {
        profile.usesHealth ? health.metrics : HealthMetrics()
    }

    private var restingText: String {
        guard let value = healthMetrics.restingHeartRate else { return "—" }
        return "\(Int(value.rounded())) al minuto"
    }

    private var hrvText: String {
        guard let value = healthMetrics.hrv else { return "—" }
        return "\(Int(value.rounded())) ms"
    }

    private var sleepText: String {
        guard let hours = healthMetrics.sleepHours else { return "—" }
        return "\(ReadinessPlanner.hoursText(hours)) ore"
    }

    private var workoutsText: String {
        guard let minutes = healthMetrics.workoutMinutes else { return "—" }
        return "\(Int(minutes.rounded())) min"
    }

    // MARK: - Consigli

    private var advice: ReadinessAdvice {
        ReadinessPlanner.advice(sessions: sessions, health: healthMetrics)
    }

    private var suggestedWorkout: Workout? {
        let matching = workouts
            .filter { $0.isPreset && $0.goal == advice.goal && !profile.loadsLimitations($0) }
            .sorted { first, second in
                let firstGap = abs(first.estimatedMinutes - profile.minutesPerSession)
                let secondGap = abs(second.estimatedMinutes - profile.minutesPerSession)
                if firstGap != secondGap { return firstGap < secondGap }
                return first.title.localizedCaseInsensitiveCompare(second.title) == .orderedAscending
            }

        if let workout = matching.first { return workout }

        return workouts.first { $0.isPreset && !profile.loadsLimitations($0) }
    }

    private var weekSessions: Int {
        let start = Calendar.current.date(byAdding: .day, value: -7, to: Date()) ?? Date()
        return sessions.filter { $0.startedAt >= start }.count
    }

    private var adviceSection: some View {
        Section {
            row("Recupero di oggi", "\(advice.score) su 100")

            Text(advice.title)
                .font(.headline)
                .fixedSize(horizontal: false, vertical: true)

            Text(advice.explanation)
                .font(.footnote)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            Text("Il profilo prevede \(profile.sessionsPerWeek) giorni a settimana: negli ultimi sette ne hai fatti \(weekSessions).")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            if let workout = suggestedWorkout {
                NavigationLink {
                    WorkoutDetailView(workout: workout)
                } label: {
                    row("Prossima seduta", workout.title)
                }
            }

            if let recovery = RecoveryAdvisor.advice(
                sessions: sessions,
                workouts: workouts,
                avoiding: profile.protectedDistricts
            ) {
                NavigationLink {
                    WorkoutDetailView(workout: recovery.workout)
                } label: {
                    row(
                        "Dal diario del dolore",
                        "\(recovery.workout.title) · fastidio \(PainScale.text(recovery.average)) su 10"
                    )
                }
            }
        } header: {
            Text("Consigli")
        } footer: {
            Text("Il punteggio segue storico, carico e dati di Salute; la seduta arriva dalle schede predefinite e tiene conto dei distretti da proteggere.")
        }
    }

    // MARK: - Riga

    private func row(_ title: String, _ value: String) -> some View {
        HStack(spacing: 8) {
            Text(title)
            Spacer(minLength: 8)
            Text(value)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.trailing)
        }
    }
}
