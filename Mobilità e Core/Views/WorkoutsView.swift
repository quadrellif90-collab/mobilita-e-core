//
//  WorkoutsView.swift
//  Mobilità e Core
//

import SwiftData
import SwiftUI
import UniformTypeIdentifiers

struct WorkoutsView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var workouts: [Workout]
    @Query(sort: \Exercise.name) private var exercises: [Exercise]
    @Query(sort: \WorkoutSession.startedAt, order: .reverse) private var sessions: [WorkoutSession]

    @AppStorage(OwnedEquipment.key) private var ownedMask = OwnedEquipment.allMask
    @AppStorage(TodayRoutinePlanner.minutesKey) private var routineMinutes = 10
    @AppStorage("movementScreenScores") private var movementScores = ""
    @AppStorage(QuickActions.requestKey) private var toolRequest = ""

    @State private var activeSheet: ActiveSheet?
    @State private var sportFilter: Sport?
    @State private var onlyFavorites = false
    @State private var search = ""
    @State private var showImporter = false
    @State private var importError: String?
    @State private var program: [Int: UUID] = [:]
    @State private var startedWorkout: Workout?
    @State private var startedDeload = false
    @State private var deloadDismissed = false
    @State private var showPlayer = false
    @State private var routineSeed = 0
    @State private var checkpoint: SessionCheckpoint?
    @State private var resumedCheckpoint: SessionCheckpoint?
    @State private var monthlyPlan: MonthlyPlan?
    @State private var dailyCheckin: DailyCheckin?
    @State private var showCheckin = false
    @State private var checkinSaved = false
    @State private var pendingWorkout: Workout?
    @State private var pendingDeload = false

    private let updates = UpdateStore.shared

    private struct ImportPayload: Identifiable {
        let data: Data
        let fileName: String
        var id: String { "\(fileName)-\(data.count)" }
    }

    private enum ActiveSheet: Identifiable {
        case settings
        case newWorkout
        case edit(Workout)
        case freeSession
        case intervalTimer
        case breathing
        case program
        case generator
        case importWorkout(ImportPayload)

        var id: String {
            switch self {
            case .settings: return "settings"
            case .newWorkout: return "new"
            case .edit(let workout): return "edit-\(workout.uid.uuidString)"
            case .freeSession: return "free"
            case .intervalTimer: return "timer"
            case .breathing: return "breath"
            case .program: return "program"
            case .generator: return "generator"
            case .importWorkout(let payload): return "import-\(payload.id)"
            }
        }
    }

    /// Le schede personalizzate in cima, poi le predefinite secondo la sequenza degli obiettivi.
    private var sortedWorkouts: [Workout] {
        workouts.sorted { first, second in
            if first.isPreset != second.isPreset { return !first.isPreset }
            let firstIndex = TrainingGoal.allCases.firstIndex(of: first.goal) ?? TrainingGoal.allCases.count
            let secondIndex = TrainingGoal.allCases.firstIndex(of: second.goal) ?? TrainingGoal.allCases.count
            if firstIndex != secondIndex { return firstIndex < secondIndex }
            return first.title.localizedCaseInsensitiveCompare(second.title) == .orderedAscending
        }
    }

    /// Testo cercato senza spazi ai lati.
    private var query: String {
        search.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// Schede con il testo nel titolo oppure fra gli esercizi che contengono.
    private var matchingWorkouts: [Workout] {
        guard !query.isEmpty else { return sortedWorkouts }
        return sortedWorkouts.filter { workout in
            workout.title.localizedStandardContains(query)
                || workout.blocks.contains { $0.name.localizedStandardContains(query) }
        }
    }

    /// Con il filtro «Preferiti» restano solo le schede con la stella.
    private var filteredWorkouts: [Workout] {
        onlyFavorites ? matchingWorkouts.filter { $0.isFavorite } : matchingWorkouts
    }

    /// Le preferite stanno in cima alla lista, tolte dalle altre sezioni.
    private var favoriteWorkouts: [Workout] {
        filteredWorkouts.filter { $0.isFavorite }
    }

    private var customWorkouts: [Workout] {
        filteredWorkouts.filter { !$0.isPreset && !$0.isFavorite }
    }

    private var presetWorkouts: [Workout] {
        let presets = filteredWorkouts.filter { $0.isPreset && !$0.isFavorite }
        guard let sportFilter else { return presets }
        return presets.filter { $0.sport == sportFilter }
    }

    private var todayWorkout: Workout? {
        guard let uid = program[WeeklyProgram.todayIndex()] else { return nil }
        return workouts.first { $0.uid == uid }
    }

    /// Il fastidio più alto per distretto nelle ultime due settimane.
    private var recentPain: [MuscleDistrict: Int] {
        let start = Calendar.current.date(byAdding: .day, value: -14, to: Date()) ?? Date()
        var levels: [MuscleDistrict: Int] = [:]

        for session in sessions where session.startedAt >= start {
            for entry in session.painEntries where entry.level > 0 {
                levels[entry.district] = max(levels[entry.district] ?? 0, entry.level)
            }
        }

        return levels
    }

    /// Le zone più deboli dell'ultima valutazione del movimento.
    private var weakZones: [MuscleDistrict] {
        MovementScreen.weakest(MovementScreen.scores(from: movementScores)).map(\.district)
    }

    /// La seduta pronta per oggi, quando il programma non ne ha una.
    private var routine: TodayRoutine {
        TodayRoutinePlanner.suggestion(
            profile: Profile.load(),
            exercises: exercises,
            minutes: routineMinutes,
            pain: recentPain,
            weak: weakZones,
            ownedMask: ownedMask,
            dayIndex: WeeklyProgram.todayIndex(),
            rotation: routineSeed
        )
    }

    /// Perché la routine c'è: nessuna settimana oppure giorno di riposo.
    private var routineSubtitle: String {
        program.isEmpty ? "Nessuna settimana ancora" : "Oggi riposo"
    }

    private var recoveryAdvice: RecoveryAdvice? {
        RecoveryAdvisor.advice(
            sessions: sessions,
            workouts: workouts,
            avoiding: Profile.load().protectedDistricts
        )
    }

    /// Vero nella settimana di scarico, finché l'avviso non viene rimandato.
    private var isDeloadWeek: Bool {
        !deloadDismissed && DeloadWeek.isDue(sessions: sessions)
    }

    private var presetSectionTitle: String {
        if let sportFilter {
            return "Pacchetti per \(sportFilter.title.lowercased())"
        }
        return "Schede predefinite"
    }

    private var weekSessions: [WorkoutSession] {
        let calendar = Calendar.current
        let start = calendar.date(byAdding: .day, value: -6, to: calendar.startOfDay(for: Date())) ?? Date()
        return sessions.filter { $0.startedAt >= start }
    }

    private var weekMinutes: Int {
        weekSessions.reduce(0) { $0 + $1.durationSeconds } / 60
    }

    private var weekSets: Int {
        weekSessions.reduce(0) { $0 + $1.completedSets }
    }

    private var greeting: String {
        let hour = Calendar.current.component(.hour, from: Date())
        switch hour {
        case 5..<13: return "Buongiorno"
        case 13..<18: return "Buon pomeriggio"
        default: return "Buonasera"
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    resumeCard
                    deloadCard
                    recoveryCard
                    header
                    checkinCard
                    todayCard
                    routineCard
                    weekOverviewCard
                    monthPlanCard
                    generatorCard
                    freeSessionCard
                    intervalTimerCard
                    breathingCard
                    updateCard
                    sportFilterRow

                    if sortedWorkouts.isEmpty {
                        EmptyStateView(
                            title: "Nessuna scheda",
                            message: "Le schede predefinite compaiono dopo il primo avvio dell'app.",
                            symbol: "square.stack.3d.up.slash"
                        )
                    } else if matchingWorkouts.isEmpty {
                        SearchEmptyState(
                            query: query,
                            message: "Nessuna scheda ha questo testo nel titolo o fra gli esercizi. Prova con il nome di un esercizio, oppure togli la ricerca.",
                            onClear: { search = "" }
                        )
                    } else if onlyFavorites && favoriteWorkouts.isEmpty {
                        EmptyStateView(
                            title: "Nessuna scheda preferita",
                            message: "Tocca a lungo una scheda e scegli «Aggiungi ai preferiti», oppure usa la stella nel dettaglio.",
                            symbol: "star"
                        )
                    } else {
                        if !favoriteWorkouts.isEmpty {
                            favoriteSection
                        }

                        if !customWorkouts.isEmpty {
                            sectionLabel("Le tue schede")
                            ForEach(customWorkouts) { workout in
                                card(workout)
                            }
                        }

                        if !presetWorkouts.isEmpty {
                            sectionLabel(presetSectionTitle)
                            ForEach(presetWorkouts) { workout in
                                card(workout)
                            }
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 28)
            }
            .background(Palette.background)
            .onAppear {
                program = WeeklyProgram.load()
                checkpoint = SessionCheckpointStore.load()
                monthlyPlan = MonthlyPlan.load()
                dailyCheckin = DailyCheckin.load()
                TodayWidgetStore.update(workouts: workouts, program: program, sessions: sessions)
                let advice = ReadinessPlanner.advice(sessions: sessions, health: HealthStore.shared.metrics)
                TodayWidgetStore.updateReadiness(score: advice.score, title: advice.title)
                Task { await ProgramReminders.schedule(workouts: workouts, program: program) }
                consumeToolRequest()
            }
            .onChange(of: toolRequest) { _, _ in
                consumeToolRequest()
            }
            .onReceive(NotificationCenter.default.publisher(for: .openTodayWorkout)) { _ in
                openToday()
            }
            .navigationTitle("Schede")
            .searchable(
                text: $search,
                placement: .navigationBarDrawer(displayMode: .always),
                prompt: "Cerca schede"
            )
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Menu {
                        Button {
                            activeSheet = .newWorkout
                        } label: {
                            Label("Nuova scheda", systemImage: "plus")
                        }
                        Button {
                            showImporter = true
                        } label: {
                            Label("Importa scheda", systemImage: "square.and.arrow.down")
                        }
                        Divider()
                        Button {
                            activeSheet = .generator
                        } label: {
                            Label("Genera la settimana", systemImage: "wand.and.stars")
                        }
                    } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel("Aggiungi scheda")
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        activeSheet = .program
                    } label: {
                        Image(systemName: "calendar")
                    }
                    .accessibilityLabel("Programma settimanale")
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        activeSheet = .settings
                    } label: {
                        Image(systemName: "gearshape")
                    }
                    .accessibilityLabel("Impostazioni")
                }
            }
            .sheet(item: $activeSheet, onDismiss: {
                activeSheet = nil
                program = WeeklyProgram.load()
                monthlyPlan = MonthlyPlan.load()
                TodayWidgetStore.update(workouts: workouts, program: program, sessions: sessions)
                Task { await ProgramReminders.schedule(workouts: workouts, program: program) }
            }) { sheet in
                switch sheet {
                case .settings:
                    SettingsView()
                case .newWorkout:
                    WorkoutEditorView(workout: nil)
                case .edit(let workout):
                    WorkoutEditorView(workout: workout)
                case .freeSession:
                    FreeSessionView()
                case .intervalTimer:
                    IntervalTimerView()
                case .breathing:
                    BreathingView()
                case .program:
                    WeeklyProgramView()
                case .generator:
                    ProgramGeneratorView()
                case .importWorkout(let payload):
                    WorkoutImportView(data: payload.data, fileName: payload.fileName)
                }
            }
            .fullScreenCover(isPresented: $showPlayer) {
                if let resumedCheckpoint {
                    PlayerView(checkpoint: resumedCheckpoint)
                } else if let startedWorkout {
                    PlayerView(workout: startedWorkout, isDeload: startedDeload)
                }
            }
            .onChange(of: showPlayer) { _, showing in
                guard !showing else { return }
                resumedCheckpoint = nil
                checkpoint = SessionCheckpointStore.load()

                let advice = ReadinessPlanner.advice(sessions: sessions, health: HealthStore.shared.metrics)
                TodayWidgetStore.updateReadiness(score: advice.score, title: advice.title)
            }
            .sheet(isPresented: $showCheckin, onDismiss: checkinClosed) {
                NavigationStack {
                    DailyCheckinView { _ in
                        checkinSaved = true
                        showCheckin = false
                    }
                }
            }
            .fileImporter(
                isPresented: $showImporter,
                allowedContentTypes: [.json],
                allowsMultipleSelection: false
            ) { result in
                handleImport(result)
            }
            .alert(
                "Importazione non riuscita",
                isPresented: Binding(get: { importError != nil }, set: { if !$0 { importError = nil } })
            ) {
                Button("OK", role: .cancel) { importError = nil }
            } message: {
                Text(importError ?? "")
            }
        }
    }

    /// La sessione interrotta si riprende esattamente da dove era.
    @ViewBuilder
    private var resumeCard: some View {
        if let checkpoint {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 12) {
                    IconBadge(symbol: "arrow.clockwise.circle", tint: Palette.orange, size: 42)

                    VStack(alignment: .leading, spacing: 2) {
                        Text("SESSIONE INTERROTTA")
                            .font(.caption.weight(.bold))
                            .kerning(1.1)
                            .foregroundStyle(Palette.orange)
                        Text(checkpoint.title)
                            .font(.title3.bold())
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    Spacer(minLength: 0)
                }

                Text("\(checkpoint.stepIndex) passi fatti · \(checkpoint.elapsedSeconds.clockString) · salvata il \(checkpoint.savedAt.formatted(date: .abbreviated, time: .shortened))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)

                HStack(spacing: 10) {
                    Button {
                        resumedCheckpoint = checkpoint
                        startedWorkout = nil
                        showPlayer = true
                    } label: {
                        Label("Riprendi", systemImage: "play.fill")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                    .buttonBorderShape(.capsule)
                    .tint(Palette.orange)

                    Button {
                        SessionCheckpointStore.clear()
                        withAnimation(.snappy) {
                            self.checkpoint = nil
                        }
                    } label: {
                        Text("Scarta")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.large)
                    .buttonBorderShape(.capsule)
                    .tint(Color.secondary)
                }
            }
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        }
    }

    @ViewBuilder
    private var deloadCard: some View {
        if isDeloadWeek, let workout = todayWorkout {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 12) {
                    IconBadge(symbol: "battery.25percent", tint: Palette.blue, size: 42)

                    VStack(alignment: .leading, spacing: 2) {
                        Text("SCARICO")
                            .font(.caption.weight(.bold))
                            .kerning(1.1)
                            .foregroundStyle(Palette.blue)
                        Text("Settimana di scarico")
                            .font(.title3.bold())
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    Spacer(minLength: 0)
                }

                Text("È la quarta settimana del tuo ciclo: conviene alleggerire. Una serie in meno per ogni esercizio e recuperi tranquilli aiutano a smaltire la stanchezza e a tornare più forti la settimana dopo.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)

                HStack(spacing: 10) {
                    Button {
                        start(workout, deload: true)
                    } label: {
                        Label("Inizia leggero", systemImage: "play.fill")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                    .buttonBorderShape(.capsule)
                    .tint(Palette.blue)

                    Button {
                        DeloadWeek.postpone()
                        withAnimation(.snappy) {
                            deloadDismissed = true
                        }
                    } label: {
                        Text("Rimanda")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.large)
                    .buttonBorderShape(.capsule)
                    .tint(Palette.blue)
                }
                .padding(.top, 2)

                Text("Oggi: \(workout.title) · circa \(workout.estimatedMinutes) min")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        }
    }

    @ViewBuilder
    private var recoveryCard: some View {
        if let advice = recoveryAdvice {
            let tint = PainScale.tint(for: Int(advice.average.rounded()))
            let sessionsText = advice.sessionCount == 1 ? "sessione" : "\(advice.sessionCount) sessioni"

            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 12) {
                    IconBadge(symbol: "shield.lefthalf.filled", tint: tint, size: 42)

                    VStack(alignment: .leading, spacing: 2) {
                        Text("RECUPERO")
                            .font(.caption.weight(.bold))
                            .kerning(1.1)
                            .foregroundStyle(tint)
                        Text("Oggi meglio recuperare")
                            .font(.title3.bold())
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    Spacer(minLength: 0)
                }

                Text("Nelle ultime \(sessionsText) il fastidio su \(advice.district.title.lowercased()) è stato in media \(PainScale.text(advice.average)) su 10. Oggi meglio una seduta leggera: articolazioni libere e respiro, senza carico.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)

                NavigationLink {
                    WorkoutDetailView(workout: advice.workout)
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "play.fill")
                            .font(.footnote.weight(.bold))
                        Text(advice.workout.title)
                            .font(.subheadline.weight(.semibold))
                            .fixedSize(horizontal: false, vertical: true)
                        Spacer(minLength: 6)
                        Text("circa \(advice.workout.estimatedMinutes) min")
                            .font(.caption)
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .buttonBorderShape(.capsule)
                .tint(tint)
                .padding(.top, 2)

                Text("L'avviso sparisce quando il fastidio medio scende sotto 6.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        }
    }

    /// Le domande di oggi: come stai, se è cambiato qualcosa, se serve il
    /// fisioterapista. Le risposte alleggeriscono la scheda o la cambiano in
    /// una seduta di recupero.
    @ViewBuilder
    private var checkinCard: some View {
        if todayWorkout != nil || !routine.exercises.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 12) {
                    IconBadge(symbol: "heart.text.square", tint: checkinTint, size: 42)

                    VStack(alignment: .leading, spacing: 2) {
                        Text("COME STAI OGGI")
                            .font(.caption.weight(.bold))
                            .kerning(1.1)
                            .foregroundStyle(checkinTint)
                        Text(dailyCheckin?.summary ?? "Prima di allenarti, dimmi come stai")
                            .font(.subheadline.weight(.semibold))
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    Spacer(minLength: 0)
                }

                Text(checkinDetail)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)

                if let dailyCheckin, dailyCheckin.needsPhysio {
                    NavigationLink {
                        ClinicalPlanView()
                    } label: {
                        Label("Aggiorna le indicazioni del fisioterapista", systemImage: "cross.case")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.large)
                    .buttonBorderShape(.capsule)
                    .tint(Palette.rose)
                }

                if dailyCheckin == nil {
                    Button {
                        pendingWorkout = nil
                        showCheckin = true
                    } label: {
                        Label("Rispondi", systemImage: "checklist")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                    .buttonBorderShape(.capsule)
                    .tint(Palette.accent)
                } else {
                    Button {
                        pendingWorkout = nil
                        showCheckin = true
                    } label: {
                        Label("Cambia come stai", systemImage: "arrow.triangle.2.circlepath")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.large)
                    .buttonBorderShape(.capsule)
                    .tint(Palette.accent)
                }
            }
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        }
    }

    /// Cosa cambia nella seduta di oggi, in una riga.
    private var checkinDetail: String {
        guard let dailyCheckin else {
            return "Come stai, se è cambiato qualcosa, se serve il fisioterapista: la scheda di oggi si alleggerisce o diventa una seduta di recupero."
        }

        return dailyCheckin.adaptationText + " Le domande tornano domani."
    }

    private var checkinTint: Color {
        guard let dailyCheckin else { return Palette.accent }
        if dailyCheckin.needsPhysio { return Palette.rose }
        return dailyCheckin.needsRest ? Palette.orange : Palette.accent
    }

    /// Apre la seduta del giorno, chiedendo prima come stai: le domande
    /// tornano una volta al giorno, prima della prima seduta.
    private func start(_ workout: Workout, deload: Bool = false) {
        pendingWorkout = workout
        pendingDeload = deload

        guard DailyCheckin.load() == nil else {
            openPending()
            return
        }

        showCheckin = true
    }

    /// Il questionario si è chiuso: si parte con la scheda adatta a oggi.
    private func checkinClosed() {
        dailyCheckin = DailyCheckin.load()

        guard checkinSaved else {
            pendingWorkout = nil
            return
        }

        checkinSaved = false
        openPending()
    }

    /// La seduta da passare al player, con le serie che oggi convengono.
    private func openPending() {
        guard let workout = pendingWorkout else { return }

        let session = DailyCheckin.load()?.session(for: workout, exercises: exercises) ?? .full(workout)

        startedWorkout = session.workout
        startedDeload = session.isRecovery ? false : pendingDeload
        pendingWorkout = nil
        showPlayer = true
    }

    @ViewBuilder
    private var todayCard: some View {
        if let workout = todayWorkout {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 8) {
                    Image(systemName: "calendar")
                        .font(.caption.weight(.bold))

                    Text("OGGI")
                        .font(.caption.weight(.bold))
                        .kerning(1.1)

                    Spacer(minLength: 6)

                    Text(Date().formatted(.dateTime.weekday(.wide).day().month(.abbreviated)))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .foregroundStyle(Palette.accent)

                HStack(spacing: 14) {
                    IconBadge(symbol: workout.goal.symbol, tint: workout.goal.tint, size: 46)

                    VStack(alignment: .leading, spacing: 3) {
                        Text(workout.title)
                            .font(.title3.bold())
                            .fixedSize(horizontal: false, vertical: true)
                        Text("\(workout.exerciseCount) esercizi · circa \(workout.estimatedMinutes) min")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    Spacer(minLength: 6)
                }

                Button {
                    start(workout)
                } label: {
                    Label("Inizia", systemImage: "play.fill")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 4)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .buttonBorderShape(.capsule)
                .tint(workout.goal.tint)
            }
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        }
    }

    /// Quando il programma non ha una scheda per oggi, la giornata propone
    /// comunque qualcosa: una routine costruita su profilo, valutazione e dolore.
    @ViewBuilder
    private var routineCard: some View {
        if todayWorkout == nil, !routine.exercises.isEmpty {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 8) {
                    Image(systemName: "sun.horizon")
                        .font(.caption.weight(.bold))

                    Text("ROUTINE DI OGGI")
                        .font(.caption.weight(.bold))
                        .kerning(1.1)

                    Spacer(minLength: 6)

                    Menu {
                        ForEach(TodayRoutinePlanner.minuteOptions, id: \.self) { value in
                            Button {
                                routineMinutes = value
                            } label: {
                                Text("\(value) min")
                            }
                        }
                    } label: {
                        Text("\(routine.minutes) min")
                            .font(.caption.weight(.semibold))
                    }
                }
                .foregroundStyle(Palette.accent)

                HStack(spacing: 14) {
                    IconBadge(symbol: routine.goal.symbol, tint: routine.goal.tint, size: 46)

                    VStack(alignment: .leading, spacing: 3) {
                        Text("Routine di oggi")
                            .font(.title3.bold())
                        Text("\(routineSubtitle) · \(routine.exercises.count) esercizi · circa \(routine.minutes) min")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    Spacer(minLength: 6)
                }

                if !routine.reason.isEmpty {
                    Text(routine.reason)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                FlowLayout(spacing: 6) {
                    ForEach(routine.exercises.prefix(4), id: \.uid) { exercise in
                        TagChip(text: exercise.name, tint: Palette.teal)
                    }

                    if routine.exercises.count > 4 {
                        TagChip(text: "+\(routine.exercises.count - 4)", tint: .secondary)
                    }
                }

                HStack(spacing: 10) {
                    Button {
                        start(routine.workout())
                    } label: {
                        Label("Inizia", systemImage: "play.fill")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                    .buttonBorderShape(.capsule)
                    .tint(Palette.accent)

                    Button {
                        withAnimation(.snappy) {
                            routineSeed += 1
                        }
                    } label: {
                        Label("Cambiala", systemImage: "arrow.triangle.2.circlepath")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.large)
                    .buttonBorderShape(.capsule)
                    .tint(Palette.accent)
                }
                .padding(.top, 2)
            }
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        }
    }

    /// Il piano di quattro settimane: da qui si passa alla successiva.
    @ViewBuilder
    private var monthPlanCard: some View {
        if let plan = monthlyPlan {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 12) {
                    IconBadge(symbol: "calendar.badge.clock", tint: Palette.indigo, size: 42)

                    VStack(alignment: .leading, spacing: 2) {
                        Text("PIANO DI QUATTRO SETTIMANE")
                            .font(.caption.weight(.bold))
                            .kerning(1.1)
                            .foregroundStyle(Palette.indigo)
                        Text(
                            plan.isDeloadWeek
                                ? "Settimana \(plan.weekNumber) di \(plan.weeks.count) · scarico"
                                : "Settimana \(plan.weekNumber) di \(plan.weeks.count)"
                        )
                        .font(.title3.bold())
                    }

                    Spacer(minLength: 0)
                }

                Text("Iniziato il \(plan.startDate.formatted(date: .abbreviated, time: .omitted)). Ogni settimana prende il posto di quella prima in Schede e nel widget; la quarta è di scarico.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)

                if plan.isLastWeek {
                    Button {
                        finishPlan()
                    } label: {
                        Label("Chiudi il piano", systemImage: "checkmark")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                    .buttonBorderShape(.capsule)
                    .tint(Palette.indigo)
                    .padding(.top, 2)
                } else {
                    Button {
                        advancePlan()
                    } label: {
                        Label("Passa alla settimana \(plan.weekNumber + 1)", systemImage: "arrow.right")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                    .buttonBorderShape(.capsule)
                    .tint(Palette.indigo)
                    .padding(.top, 2)
                }
            }
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        }
    }

    /// Porta la settimana dopo nel programma, nel widget e nei promemoria.
    private func advancePlan() {
        guard let stored = monthlyPlan else { return }

        let plan = stored.advanced()
        plan.save()
        monthlyPlan = plan

        program = plan.currentProgram
        WeeklyProgram.save(program)
        TodayWidgetStore.update(workouts: workouts, program: program, sessions: sessions)
        Task { await ProgramReminders.schedule(workouts: workouts, program: program) }
    }

    private func finishPlan() {
        MonthlyPlan.clear()
        withAnimation(.snappy) {
            monthlyPlan = nil
        }
    }

    private func card(_ workout: Workout) -> some View {
        NavigationLink {
            WorkoutDetailView(workout: workout)
        } label: {
            WorkoutCard(workout: workout)
        }
        .buttonStyle(.plain)
        .contextMenu {
            Button {
                toggleFavorite(workout)
            } label: {
                Label(
                    workout.isFavorite ? "Rimuovi dai preferiti" : "Aggiungi ai preferiti",
                    systemImage: workout.isFavorite ? "star.slash" : "star"
                )
            }
            Button {
                activeSheet = .edit(workout)
            } label: {
                Label("Modifica", systemImage: "slider.horizontal.3")
            }
            Button {
                duplicate(workout)
            } label: {
                Label("Duplica", systemImage: "plus.square.on.square")
            }
            if !workout.isPreset {
                Button(role: .destructive) {
                    delete(workout)
                } label: {
                    Label("Elimina", systemImage: "trash")
                }
            }
        }
    }

    /// Quando su GitHub c'è una build più nuova, un promemoria in fondo a Schede.
    @ViewBuilder
    private var updateCard: some View {
        if updates.updateAvailable, let link = updates.releaseURL, let url = URL(string: link) {
            Link(destination: url) {
                HStack(spacing: 14) {
                    IconBadge(symbol: "arrow.down.circle", tint: Palette.orange, size: 44)

                    VStack(alignment: .leading, spacing: 3) {
                        Text("Aggiornamento disponibile")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.primary)
                        Text("Build \(updates.latestBuild ?? 0): scarica l'IPA e installala sopra questa.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.leading)
                    }

                    Spacer()

                    Image(systemName: "arrow.up.right")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.tertiary)
                }
                .padding(16)
                .background(Palette.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            }
            .buttonStyle(.plain)
        }
    }

    private var weekOverviewCard: some View {
        NavigationLink {
            WeekOverviewView()
        } label: {
            HStack(spacing: 14) {
                IconBadge(symbol: "calendar", tint: Palette.indigo, size: 44)

                VStack(alignment: .leading, spacing: 3) {
                    Text("La settimana")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                    Text("Sette giorni, schede e minuti")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.leading)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
            .padding(16)
            .background(Palette.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private var generatorCard: some View {
        Button {
            activeSheet = .generator
        } label: {
            HStack(spacing: 14) {
                IconBadge(symbol: "wand.and.stars", tint: Palette.indigo, size: 44)

                VStack(alignment: .leading, spacing: 3) {
                    Text("Genera la settimana")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                    Text("Obiettivo, giorni e minuti: la compongo io")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.leading)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
            .padding(16)
            .background(Palette.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private var freeSessionCard: some View {
        Button {
            activeSheet = .freeSession
        } label: {
            HStack(spacing: 14) {
                IconBadge(symbol: "stopwatch", tint: Palette.accent, size: 44)

                VStack(alignment: .leading, spacing: 3) {
                    Text("Allenamento libero")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                    Text("Scegli gli esercizi e parti subito, senza scheda")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.leading)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
            .padding(16)
            .background(Palette.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private var intervalTimerCard: some View {
        Button {
            activeSheet = .intervalTimer
        } label: {
            HStack(spacing: 14) {
                IconBadge(symbol: "timer", tint: Palette.accent, size: 44)

                VStack(alignment: .leading, spacing: 3) {
                    Text("Timer intervalli")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                    Text("Lavoro e recupero a tempo, senza esercizi")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.leading)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
            .padding(16)
            .background(Palette.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private var breathingCard: some View {
        Button {
            activeSheet = .breathing
        } label: {
            HStack(spacing: 14) {
                IconBadge(symbol: "lungs.fill", tint: Palette.teal, size: 44)

                VStack(alignment: .leading, spacing: 3) {
                    Text("Respiro guidato")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                    Text("Box, rilassamento e coerenza a tempo")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.leading)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
            .padding(16)
            .background(Palette.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private var sportFilterRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                FilterChip(text: "Preferiti", isSelected: onlyFavorites, tint: Palette.amber) {
                    onlyFavorites.toggle()
                }
                FilterChip(text: "Tutti", isSelected: sportFilter == nil && !onlyFavorites) {
                    sportFilter = nil
                    onlyFavorites = false
                }
                ForEach(Sport.allCases) { sport in
                    FilterChip(text: sport.title, isSelected: sportFilter == sport, tint: sport.tint) {
                        sportFilter = sportFilter == sport ? nil : sport
                    }
                }
            }
            .padding(.horizontal, 20)
        }
        .padding(.horizontal, -20)
        .padding(.top, -4)
    }

    private func sectionLabel(_ text: String) -> some View {
        Text(text)
            .font(.headline)
            .padding(.top, 4)
    }

    private var favoriteSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: "star.fill")
                    .font(.caption.weight(.bold))
                Text("Preferite")
                    .font(.headline)
                Spacer()
                Text("\(favoriteWorkouts.count)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .foregroundStyle(Palette.amber)

            ForEach(favoriteWorkouts) { workout in
                card(workout)
            }
        }
    }

    private func toggleFavorite(_ workout: Workout) {
        withAnimation(.snappy) {
            workout.isFavorite.toggle()
        }
        try? modelContext.save()
    }

    /// Apre il player sulla scheda di oggi, come dal tocco sul widget: prima
    /// però chiede come stai, una volta al giorno.
    private func openToday() {
        program = WeeklyProgram.load()

        guard let workout = todayWorkout else { return }

        start(workout, deload: isDeloadWeek)
    }

    /// Apre lo strumento chiesto dalle azioni rapide dell'icona.
    private func consumeToolRequest() {
        guard !toolRequest.isEmpty else { return }

        let tool = toolRequest
        toolRequest = ""

        switch tool {
        case QuickActions.free:
            activeSheet = .freeSession
        case QuickActions.timer:
            activeSheet = .intervalTimer
        case QuickActions.breathing:
            activeSheet = .breathing
        default:
            break
        }
    }

    private func duplicate(_ workout: Workout) {
        let copy = Workout(
            title: workout.title + " copia",
            subtitle: workout.subtitle,
            focus: workout.focus,
            goal: workout.goal,
            isPreset: false,
            isFavorite: workout.isFavorite,
            blocks: workout.blocks,
            isCircuit: workout.isCircuit,
            rounds: workout.rounds,
            roundRestSeconds: workout.roundRestSeconds
        )
        modelContext.insert(copy)
        try? modelContext.save()
    }

    private func delete(_ workout: Workout) {
        modelContext.delete(workout)
        try? modelContext.save()
    }

    private func handleImport(_ result: Result<[URL], Error>) {
        switch result {
        case .success(let urls):
            guard let url = urls.first else { return }

            let scoped = url.startAccessingSecurityScopedResource()
            defer {
                if scoped { url.stopAccessingSecurityScopedResource() }
            }

            guard let data = try? Data(contentsOf: url), !data.isEmpty else {
                importError = "Non riesco a leggere il file scelto."
                return
            }

            activeSheet = .importWorkout(ImportPayload(data: data, fileName: url.lastPathComponent))
        case .failure:
            importError = "Non riesco ad aprire il file scelto."
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                Text(greeting.uppercased())
                    .font(.caption.weight(.bold))
                    .kerning(1.2)
                    .foregroundStyle(Palette.accent)
                Text("Pronto per la sessione di oggi?")
                    .font(.title2.bold())
                Text("Scegli un obiettivo e lascia che il player scandisca riscaldamento, lavoro e stretching.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            HStack(spacing: 10) {
                StatTile(value: "\(weekSessions.count)", label: "sessioni · 7 giorni")
                StatTile(value: "\(weekMinutes)", label: "minuti")
                StatTile(value: "\(weekSets)", label: "serie")
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }
}

struct WorkoutCard: View {
    let workout: Workout

    private var badgeSymbol: String {
        workout.sport?.symbol ?? workout.goal.symbol
    }

    private var badgeTitle: String {
        if let sport = workout.sport {
            return "PACCHETTO \(sport.title.uppercased())"
        }
        return workout.goal.title.uppercased()
    }

    private var badgeTint: Color {
        workout.sport?.tint ?? workout.goal.tint
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 10) {
                Image(systemName: badgeSymbol)
                    .font(.caption.weight(.bold))
                Text(badgeTitle)
                    .font(.caption2.weight(.bold))
                    .kerning(0.8)
                if !workout.isPreset {
                    Text("PERSONALE")
                        .font(.caption2.weight(.bold))
                        .kerning(0.8)
                        .foregroundStyle(.secondary)
                }
                if workout.isFavorite {
                    Image(systemName: "star.fill")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(Palette.amber)
                }
                Spacer()
                Text("circa \(workout.estimatedMinutes) min")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
            }
            .foregroundStyle(badgeTint)

            VStack(alignment: .leading, spacing: 4) {
                Text(workout.title)
                    .font(.title3.bold())
                    .foregroundStyle(.primary)
                Text(workout.subtitle)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Divider()

            HStack(spacing: 14) {
                Label("\(workout.exerciseCount) esercizi", systemImage: "list.bullet")
                Label("\(workout.setCount) serie", systemImage: "repeat")
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
            .font(.caption)
            .foregroundStyle(.secondary)
        }
        .padding(18)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }
}
