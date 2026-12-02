//
//  IntegrationsView.swift
//  Mobilità e Core
//

import SwiftData
import SwiftUI

struct IntegrationsView: View {
    @Query(sort: \WorkoutSession.startedAt, order: .reverse) private var sessions: [WorkoutSession]
    @Query private var workouts: [Workout]

    private let health = HealthStore.shared
    private let intervals = IntervalsService.shared

    /// Chiave e identificativo atleta scritti a mano, tenuti solo nel portachiavi.
    @State private var keyDraft = ""
    @State private var athleteDraft = ""

    /// Punteggi e data della valutazione del movimento, salvati sul dispositivo.
    @AppStorage("movementScreenScores") private var movementScores = ""
    @AppStorage("movementScreenTimestamp") private var movementTimestamp = 0.0

    private struct ServiceItem: Identifiable {
        let name: String
        let symbol: String
        let detail: String
        let state: String

        var id: String { name }
    }

    private let services: [ServiceItem] = [
        ServiceItem(
            name: "Strava",
            symbol: "figure.run",
            detail: "Attività, minuti e carico degli allenamenti che carichi su Strava.",
            state: "OAuth"
        ),
        ServiceItem(
            name: "Garmin Connect",
            symbol: "location.north.circle",
            detail: "Sonno, variabilità, Body Battery e allenamenti dal tuo orologio.",
            state: "OAuth"
        ),
        ServiceItem(
            name: "Whoop",
            symbol: "waveform.path.ecg",
            detail: "Recovery, variabilità e strain di ogni giornata.",
            state: "OAuth"
        ),
        ServiceItem(
            name: "Oura e Noop",
            symbol: "moon.zzz",
            detail: "Sonno, readiness e temperatura basale dell'anello.",
            state: "OAuth"
        )
    ]

    /// Il profilo personale, letto dalle preferenze del telefono.
    private var profile: Profile {
        Profile.load()
    }

    /// I dati di Salute con sopra quelli di Intervals, quando mancano; con
    /// l'interruttore del profilo spento i consigli usano solo lo storico.
    private var metrics: HealthMetrics {
        guard profile.usesHealth else { return HealthMetrics() }

        var merged = health.metrics

        if let latest = intervals.latest {
            if merged.hrv == nil { merged.hrv = latest.hrv }
            if merged.restingHeartRate == nil { merged.restingHeartRate = latest.restingHeartRate }
            if merged.sleepHours == nil { merged.sleepHours = latest.sleepHours }
        }

        return merged
    }

    private var advice: ReadinessAdvice {
        ReadinessPlanner.advice(sessions: sessions, health: metrics)
    }

    /// La scheda predefinita che non carica i distretti da proteggere.
    private var suggestedWorkout: Workout? {
        let matching = workouts.filter {
            $0.isPreset && $0.goal == advice.goal && !profile.loadsLimitations($0)
        }

        return matching.first
            ?? workouts.first { $0.isPreset && $0.goal == advice.goal }
            ?? workouts.first { $0.isPreset }
    }

    private var scoreTint: Color {
        if advice.score < 45 { return Palette.orange }
        if advice.score < 70 { return Palette.amber }
        return Palette.green
    }

    private var loadTint: Color {
        switch advice.load.level {
        case .alto: return Palette.orange
        case .basso: return Palette.blue
        case .nellaMedia: return Palette.green
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                healthCard
                intervalsCard
                readinessCard
                movementCard
                servicesCard
                privacyCard
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 28)
        }
        .background(Palette.background)
        .navigationTitle("Integrazioni")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            if health.isRequested {
                await health.refresh()
            }
            if intervals.isConfigured {
                await intervals.refresh()
            } else if athleteDraft.isEmpty {
                athleteDraft = ApiKeyManager.shared.get(key: "INTERVALS_ATHLETE_ID") ?? ""
            }
        }
    }

    // MARK: - Apple Salute

    private var healthCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                IconBadge(symbol: "heart.text.square", tint: Palette.red, size: 42)

                VStack(alignment: .leading, spacing: 2) {
                    Text("Apple Salute")
                        .font(.title3.bold())
                    Text(health.isRequested ? "Collegato" : "Non collegato")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer(minLength: 0)

                if health.isRequested {
                    TagChip(text: "LETTURA", tint: Palette.green)
                }
            }

            Text("Battito a riposo, variabilità cardiaca, sonno e allenamenti: l'app li legge per calcolare carico e prossima seduta, e scrive ogni sessione come allenamento. Nient'altro viene scritto in Salute.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            if !health.isAvailable {
                Text("Apple Salute non è disponibile su questo dispositivo.")
                    .font(.footnote)
                    .foregroundStyle(Palette.orange)
            } else if !health.isRequested {
                Button {
                    Task { await health.requestAuthorization() }
                } label: {
                    Label("Collega Apple Salute", systemImage: "heart")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .buttonBorderShape(.capsule)
                .tint(Palette.accent)
            } else {
                metricGrid

                HStack(spacing: 12) {
                    Button {
                        Task { await health.refresh() }
                    } label: {
                        Label("Aggiorna", systemImage: "arrow.clockwise")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.large)
                    .buttonBorderShape(.capsule)
                    .tint(Palette.accent)
                    .disabled(health.isLoading)

                    if let date = health.metrics.updatedAt {
                        Text("Letto alle \(date.formatted(date: .omitted, time: .shortened))")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                if !health.canSaveWorkouts {
                    Button {
                        Task { await health.requestAuthorization() }
                    } label: {
                        Label("Consenti la scrittura", systemImage: "square.and.arrow.down")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.large)
                    .buttonBorderShape(.capsule)
                    .tint(Palette.accent)

                    Text("Per registrare le sessioni in Salute, attiva la scrittura in Impostazioni → Salute → Accesso ai dati e dispositivi → Mobilità e Core.")
                        .font(.footnote)
                        .foregroundStyle(Palette.orange)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            if let error = health.errorMessage {
                Text(error)
                    .font(.footnote)
                    .foregroundStyle(Palette.orange)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private var metricGrid: some View {
        VStack(spacing: 10) {
            HStack(spacing: 10) {
                StatTile(value: hrvText, label: "variabilità · ms")
                StatTile(value: restingText, label: "battito a riposo")
            }
            HStack(spacing: 10) {
                StatTile(value: sleepText, label: "sonno · ore")
                StatTile(value: workoutText, label: "allenamenti · min")
            }
        }
    }

    private var hrvText: String {
        guard let hrv = health.metrics.hrv else { return "—" }
        return "\(Int(hrv.rounded()))"
    }

    private var restingText: String {
        guard let value = health.metrics.restingHeartRate else { return "—" }
        return "\(Int(value.rounded()))"
    }

    private var sleepText: String {
        guard let hours = health.metrics.sleepHours else { return "—" }
        return ReadinessPlanner.hoursText(hours)
    }

    private var workoutText: String {
        guard let minutes = health.metrics.workoutMinutes else { return "—" }
        return "\(Int(minutes.rounded()))"
    }

    // MARK: - Carico e recupero

    private var readinessCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Carico e recupero")
                .font(.title3.bold())

            HStack(alignment: .center, spacing: 16) {
                scoreRing

                VStack(alignment: .leading, spacing: 4) {
                    Text(advice.title)
                        .font(.headline)
                        .fixedSize(horizontal: false, vertical: true)

                    Text(advice.load.level.title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(loadTint)

                    Text("Ultimi 7 giorni \(advice.load.acuteMinutes) min · media \(advice.load.chronicMinutes) min a settimana · \(advice.load.ratioText)×")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: 0)
            }

            Text(advice.explanation)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            if let workout = suggestedWorkout {
                NavigationLink {
                    WorkoutDetailView(workout: workout)
                } label: {
                    HStack(spacing: 12) {
                        IconBadge(symbol: workout.goal.symbol, tint: workout.goal.tint, size: 40)

                        VStack(alignment: .leading, spacing: 2) {
                            Text("Prossima seduta consigliata")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Text(workout.title)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.primary)
                        }

                        Spacer(minLength: 6)

                        Text("circa \(workout.estimatedMinutes) min")
                            .font(.caption)
                            .foregroundStyle(.secondary)

                        Image(systemName: "chevron.right")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.tertiary)
                    }
                    .padding(14)
                    .background(Palette.inset, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                }
                .buttonStyle(.plain)
            } else {
                Text("Le schede predefinite compaiono dopo il primo avvio: qui arriverà la seduta consigliata.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            if !advice.usesHealth {
                Text("Senza i dati di Apple Salute il calcolo usa solo il tuo storico. Collegala per tenere conto anche di sonno, variabilità e battito a riposo.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private var scoreRing: some View {
        ZStack {
            Circle()
                .stroke(Color.primary.opacity(0.08), lineWidth: 11)

            Circle()
                .trim(from: 0, to: Double(advice.score) / 100)
                .stroke(scoreTint, style: StrokeStyle(lineWidth: 11, lineCap: .round))
                .rotationEffect(.degrees(-90))

            VStack(spacing: 0) {
                Text("\(advice.score)")
                    .font(.system(size: 30, weight: .bold, design: .rounded))
                    .monospacedDigit()
                Text("su 100")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(width: 104, height: 104)
    }

    // MARK: - Intervals

    private var intervalsCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                IconBadge(symbol: "chart.bar.xaxis", tint: Palette.indigo, size: 42)

                VStack(alignment: .leading, spacing: 2) {
                    Text("Intervals.icu")
                        .font(.title3.bold())
                    Text(intervals.isConfigured ? "Collegato in sola lettura" : "Non configurato")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer(minLength: 0)

                TagChip(
                    text: intervals.isConfigured ? "LETTURA" : "CHIAVE",
                    tint: intervals.isConfigured ? Palette.green : Color.secondary
                )
            }

            Text("Intervals importa le attività di Strava e Garmin e ne calcola forma e fatica: da lì arrivano variabilità, battito a riposo e sonno. Serve la chiave API personale del tuo account.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            if intervals.isConfigured {
                intervalsMetrics

                HStack(spacing: 12) {
                    Button {
                        Task { await intervals.refresh() }
                    } label: {
                        Label("Aggiorna", systemImage: "arrow.clockwise")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.large)
                    .buttonBorderShape(.capsule)
                    .tint(Palette.accent)
                    .disabled(intervals.isLoading)

                    if let date = intervals.lastRead {
                        Text("Letto alle \(date.formatted(date: .omitted, time: .shortened))")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            } else {
                VStack(alignment: .leading, spacing: 10) {
                    SecureField("Chiave API di Intervals", text: $keyDraft)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .textContentType(.password)
                        .padding(12)
                        .background(Palette.inset, in: RoundedRectangle(cornerRadius: 14, style: .continuous))

                    TextField("Identificativo atleta (facoltativo)", text: $athleteDraft)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .keyboardType(.numbersAndPunctuation)
                        .padding(12)
                        .background(Palette.inset, in: RoundedRectangle(cornerRadius: 14, style: .continuous))

                    Button {
                        saveIntervalsCredentials()
                    } label: {
                        Label("Salva la chiave", systemImage: "lock")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                    .buttonBorderShape(.capsule)
                    .tint(Palette.accent)
                    .disabled(keyDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

                    Text("La chiave la crei su Intervals alla voce Settings → Developer. Resta nel portachiavi di questo iPhone: non finisce nei sorgenti, nel file di backup né in un server.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            if let error = intervals.errorMessage {
                Text(error)
                    .font(.footnote)
                    .foregroundStyle(Palette.orange)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    // MARK: - Chiave di Intervals

    /// Scrive chiave e identificativo atleta nel portachiavi e rilegge i dati.
    private func saveIntervalsCredentials() {
        let key = keyDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !key.isEmpty else { return }

        ApiKeyManager.shared.save(key: "INTERVALS_API_KEY", value: key)

        let athlete = athleteDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        if athlete.isEmpty {
            ApiKeyManager.shared.remove(key: "INTERVALS_ATHLETE_ID")
        } else {
            ApiKeyManager.shared.save(key: "INTERVALS_ATHLETE_ID", value: athlete)
        }

        keyDraft = ""
        athleteDraft = ""
        Task { await intervals.refresh() }
    }

    private var intervalsMetrics: some View {
        VStack(spacing: 10) {
            HStack(spacing: 10) {
                StatTile(value: intervalsHRVText, label: "variabilità · ms")
                StatTile(value: intervalsRestingText, label: "battito a riposo")
            }
            HStack(spacing: 10) {
                StatTile(value: intervalsSleepText, label: "sonno · ore")
                StatTile(value: intervalsLoadText, label: "forma · fatica")
            }
        }
    }

    private var intervalsHRVText: String {
        guard let hrv = intervals.latest?.hrv else { return "—" }
        return "\(Int(hrv.rounded()))"
    }

    private var intervalsRestingText: String {
        guard let value = intervals.latest?.restingHeartRate else { return "—" }
        return "\(Int(value.rounded()))"
    }

    private var intervalsSleepText: String {
        guard let hours = intervals.latest?.sleepHours else { return "—" }
        return ReadinessPlanner.hoursText(hours)
    }

    private var intervalsLoadText: String {
        guard let fitness = intervals.latest?.fitness else { return "—" }
        let fatigue = intervals.latest?.fatigue.map { "\(Int($0.rounded()))" } ?? "—"
        return "\(Int(fitness.rounded())) · \(fatigue)"
    }

    // MARK: - Valutazione del movimento

    private var movementCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                IconBadge(symbol: "figure.mind.and.body", tint: Palette.indigo, size: 42)

                VStack(alignment: .leading, spacing: 2) {
                    Text("Valutazione del movimento")
                        .font(.title3.bold())
                    Text(movementSubtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer(minLength: 0)

                TagChip(
                    text: movementScore > 0 ? "\(movementScore)/100" : "5 TEST",
                    tint: movementScore > 0 ? Palette.green : Color.secondary
                )
            }

            Text("Cinque prove di movimento dicono da dove ripartire: il punteggio sceglie le zone da allenare nelle prossime quattro settimane.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            NavigationLink {
                MovementScreenView()
            } label: {
                Label(
                    movementScore > 0 ? "Rivedi la valutazione" : "Fai i cinque test",
                    systemImage: "figure.mind.and.body"
                )
                .font(.subheadline.weight(.semibold))
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .controlSize(.large)
            .buttonBorderShape(.capsule)
            .tint(Palette.accent)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private var movementScore: Int {
        MovementScreen.score(MovementScreen.scores(from: movementScores))
    }

    private var movementSubtitle: String {
        guard let date = MovementScreen.date(from: movementTimestamp) else {
            return "Non ancora fatta: due minuti"
        }
        if MovementScreen.needsRetest(movementTimestamp) {
            return "Ultima volta il \(date.formatted(date: .abbreviated, time: .omitted)) · da rifare"
        }
        return "Ultima volta il \(date.formatted(date: .abbreviated, time: .omitted))"
    }

    // MARK: - Altri servizi

    private var servicesCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Altri servizi")
                .font(.title3.bold())

            Text("Strava, Garmin, Whoop e Oura chiedono un accesso OAuth con l'app registrata sul loro sito, che da qui non posso creare: i loro dati arrivano comunque, perché Garmin, Whoop e Oura scrivono in Apple Salute e Intervals legge Strava e Garmin.")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            VStack(spacing: 0) {
                ForEach(Array(services.enumerated()), id: \.offset) { index, service in
                    serviceRow(service)

                    if index < services.count - 1 {
                        Divider()
                    }
                }
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private func serviceRow(_ service: ServiceItem) -> some View {
        HStack(spacing: 12) {
            IconBadge(symbol: service.symbol, tint: .secondary, size: 38)

            VStack(alignment: .leading, spacing: 2) {
                Text(service.name)
                    .font(.subheadline.weight(.semibold))
                Text(service.detail)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 8)

            TagChip(text: service.state, tint: .secondary)
        }
        .padding(.vertical, 10)
    }

    // MARK: - Privacy

    private var privacyCard: some View {
        HStack(alignment: .top, spacing: 14) {
            IconBadge(symbol: "lock", tint: .secondary, size: 40)

            Text("I dati di Salute si leggono sul dispositivo e non passano da nessun server; le sessioni si scrivono in Salute come allenamento solo se dai il permesso, e non vengono esportate nel backup.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            Spacer(minLength: 0)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }
}
