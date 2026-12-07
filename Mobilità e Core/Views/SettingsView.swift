//
//  SettingsView.swift
//  Mobilità e Core
//

import SwiftData
import SwiftUI

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    @Query private var workouts: [Workout]
    @Query private var exercises: [Exercise]

    @State private var libraryNote: String?
    @State private var demoNote: String?
    @State private var syncingDemos = false

    @AppStorage("playerSound") private var sound = true
    @AppStorage("playerHaptics") private var haptics = true
    @AppStorage("playerVoice") private var voice = false
    @AppStorage("playerCountdown") private var countdown = 5
    @AppStorage("reminderEnabled") private var reminderEnabled = false
    @AppStorage("reminderDaysMask") private var reminderDaysMask = 21
    @AppStorage("reminderHour") private var reminderHour = 18
    @AppStorage("reminderMinute") private var reminderMinute = 30
    @AppStorage("ownedEquipmentMask") private var ownedEquipment = OwnedEquipment.allMask
    @AppStorage("programReminderEnabled") private var programReminder = false
    @AppStorage("programReminderHour") private var programReminderHour = 18
    @AppStorage("programReminderMinute") private var programReminderMinute = 30

    @State private var showReminders = false
    @State private var showBackup = false
    @State private var showIntro = false
    @State private var showDeleteAll = false
    @State private var asideNote: String?

    private let updates = UpdateStore.shared

    /// L'orario scelto per il promemoria dei giorni di allenamento.
    private var programReminderTime: Binding<Date> {
        Binding(
            get: {
                var components = DateComponents()
                components.hour = programReminderHour
                components.minute = programReminderMinute
                return Calendar.current.date(from: components) ?? Date()
            },
            set: { date in
                let components = Calendar.current.dateComponents([.hour, .minute], from: date)
                programReminderHour = components.hour ?? 18
                programReminderMinute = components.minute ?? 30
            }
        )
    }

    private var programReminderTimeText: String {
        String(format: "%02d:%02d", programReminderHour, programReminderMinute)
    }

    /// Riscrive gli avvisi con le schede del programma.
    private func updateProgramReminders() {
        let program = WeeklyProgram.load()
        Task { await ProgramReminders.schedule(workouts: workouts, program: program) }
    }

    /// Accende o spegne un attrezzo fra quelli che hai.
    private func binding(for equipment: Equipment) -> Binding<Bool> {
        Binding(
            get: { OwnedEquipment.owns(equipment, mask: ownedEquipment) },
            set: { isOn in
                let bit = 1 << OwnedEquipment.index(of: equipment)
                if isOn {
                    ownedEquipment |= bit
                } else {
                    ownedEquipment &= ~bit
                }
            }
        )
    }

    private var reminderSummary: String {
        guard reminderEnabled, reminderDaysMask != 0 else { return "Disattivato" }

        let names = ReminderDay.allCases.compactMap { day in
            reminderDaysMask & (1 << day.rawValue) != 0 ? day.shortName : nil
        }
        let time = String(format: "%02d:%02d", reminderHour, reminderMinute)
        return "\(names.joined(separator: ", ")) · \(time)"
    }

    /// Riga del profilo: esperienza, giorni, minuti e distretti da proteggere.
    private var profileSummary: String {
        let stored = Profile.load()
        var parts = [
            stored.level.title,
            "\(stored.sessionsPerWeek) giorni",
            "\(stored.minutesPerSession) min"
        ]
        if !stored.limitations.isEmpty {
            parts.append("da proteggere: \(stored.limitationsText)")
        }
        return parts.joined(separator: " · ")
    }

    /// "1.0": la versione leggibile dell'app.
    private var appVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
    }

    /// Una riga che apre un indirizzo del repository.
    @ViewBuilder
    private func documentRow(_ title: String, _ link: String) -> some View {
        if let url = URL(string: link) {
            Link(title, destination: url)
        } else {
            Text(title)
        }
    }

    /// Cerca e salva la dimostrazione di tutti gli esercizi che non ce l'hanno,
    /// prima in italiano e poi in inglese, dal catalogo libero di wger.de.
    private func syncDemos() {
        guard !syncingDemos else { return }

        syncingDemos = true
        demoNote = "Cerco le dimostrazioni di \(exercises.count) esercizi nel catalogo libero…"

        Task {
            let missing = exercises.filter { $0.gifData == nil }

            guard !missing.isEmpty else {
                syncingDemos = false
                demoNote = "Tutti gli esercizi hanno già la loro dimostrazione."
                return
            }

            let found = await DemoLibrary.shared.matches(for: missing.map(\.name))
            var saved = 0

            for exercise in missing {
                guard
                    let demo = found[exercise.name],
                    let url = demo.image,
                    let (data, _) = try? await URLSession.shared.data(from: url)
                else { continue }

                exercise.gifData = data
                ExerciseImageCache.clear(uid: exercise.uid)
                saved += 1
            }

            try? modelContext.save()
            syncingDemos = false
            demoNote = saved == 0
                ? "Nessuna dimostrazione nuova: i \(missing.count) esercizi senza non hanno una corrispondenza nel catalogo."
                : "Dimostrazioni salvate: \(saved) nuove su \(missing.count) esercizi senza."
        }
    }

    /// Cancella i dati dell'utente e ricrea la libreria di partenza.
    private func deleteAllData() {
        try? modelContext.delete(model: WorkoutSession.self)
        try? modelContext.delete(model: Workout.self)
        try? modelContext.delete(model: Exercise.self)
        try? modelContext.delete(model: BodyMeasurement.self)
        try? modelContext.delete(model: ProgressPhoto.self)
        try? modelContext.save()

        WeeklyProgram.clear()
        MonthlyPlan.clear()
        SessionCheckpointStore.clear()
        ClinicalPlan.clear()
        DailyCheckin.clear()
        MovementScreenHistory.clear()

        let defaults = UserDefaults.standard
        defaults.removeObject(forKey: Profile.storageKey)
        defaults.removeObject(forKey: OwnedEquipment.key)
        defaults.removeObject(forKey: "movementScreenScores")
        defaults.removeObject(forKey: "movementScreenTimestamp")
        defaults.removeObject(forKey: TodayRoutinePlanner.minutesKey)

        LibraryImporter.bootstrap(context: modelContext)
        TodayWidgetStore.update(workouts: [], program: [:], sessions: [])

        libraryNote = LibraryImporter.lastProblem
            ?? "Dati eliminati: libreria e schede predefinite ricreate."
    }

    private var monitor: CloudSyncMonitor {
        CloudSyncMonitor.shared
    }

    private var syncSymbol: String {
        if monitor.containerError != nil { return "exclamationmark.icloud" }
        guard monitor.accountAvailable else { return "icloud.slash" }
        switch monitor.status {
        case .idle: return "icloud"
        case .syncing: return "icloud.and.arrow.up"
        case .synced: return "checkmark.icloud"
        case .error: return "exclamationmark.icloud"
        }
    }

    private var syncTint: Color {
        if monitor.containerError != nil { return Palette.orange }
        guard monitor.accountAvailable else { return Palette.orange }
        switch monitor.status {
        case .synced: return Palette.green
        case .error: return Palette.orange
        default: return Palette.accent
        }
    }

    private var syncTitle: String {
        if monitor.containerError != nil { return "Sincronizzazione non attiva" }
        guard monitor.accountAvailable else { return "iCloud non disponibile" }
        switch monitor.status {
        case .idle: return "Sincronizzazione attiva"
        case .syncing: return "Sincronizzazione in corso…"
        case .synced: return "Sincronizzato"
        case .error: return "Errore di sincronizzazione"
        }
    }

    private var syncMessage: String {
        if let error = monitor.containerError {
            return "I dati restano su questo dispositivo. \(error)"
        }
        guard monitor.accountAvailable else {
            return "Accedi a iCloud nelle Impostazioni del dispositivo per sincronizzare libreria, schede e storico."
        }
        switch monitor.status {
        case .idle:
            return "I dati si allineano al prossimo scambio con iCloud."
        case .syncing:
            return "Scambio dati con il database privato in corso."
        case .synced:
            if let date = monitor.lastEventDate {
                let kind = monitor.lastEventKind ?? "Sincronizzazione"
                return "\(kind) completata alle \(date.formatted(date: .omitted, time: .shortened))."
            }
            return "Dati allineati con il tuo iCloud."
        case .error(let reason):
            return reason
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Persona") {
                    NavigationLink {
                        ProfileView()
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: "person.crop.circle")
                                .font(.subheadline)
                                .foregroundStyle(Palette.indigo)
                                .frame(width: 26)

                            VStack(alignment: .leading, spacing: 2) {
                                Text("Profilo")
                                    .font(.subheadline)
                                    .foregroundStyle(.primary)
                                Text(profileSummary)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }

                            Spacer()

                            Image(systemName: "chevron.right")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.tertiary)
                        }
                    }

                    Button {
                        showIntro = true
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: "sparkles")
                                .font(.subheadline)
                                .foregroundStyle(Palette.indigo)
                                .frame(width: 26)

                            VStack(alignment: .leading, spacing: 2) {
                                Text("Rivedi il primo avvio")
                                    .font(.subheadline)
                                    .foregroundStyle(.primary)
                                Text("Obiettivo, attrezzi e protezione in cinque passi")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }

                            Spacer()

                            Image(systemName: "chevron.right")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.tertiary)
                        }
                    }
                }

                Section("Player") {
                    Toggle("Suoni", isOn: $sound)
                    Toggle("Vibrazione", isOn: $haptics)
                    Toggle("Voce che guida", isOn: $voice)
                    Picker("Countdown iniziale", selection: $countdown) {
                        Text("3 secondi").tag(3)
                        Text("5 secondi").tag(5)
                        Text("10 secondi").tag(10)
                    }
                }

                Section("Sessione") {
                    Label("Lo schermo resta acceso durante l'allenamento.", systemImage: "sun.max")
                        .font(.footnote)
                    Label("L'audio segue l'interruttore del silenzioso.", systemImage: "speaker.slash")
                        .font(.footnote)
                }

                Section {
                    HStack(spacing: 12) {
                        Image(systemName: Equipment.corpoLibero.symbol)
                            .font(.subheadline)
                            .foregroundStyle(Palette.accent)
                            .frame(width: 26)

                        VStack(alignment: .leading, spacing: 2) {
                            Text("Corpo libero")
                                .font(.subheadline)
                            Text("Sempre disponibile")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.vertical, 2)

                    ForEach(Equipment.allCases) { equipment in
                        if equipment != .corpoLibero {
                            Toggle(equipment.title, isOn: binding(for: equipment))
                        }
                    }
                } header: {
                    Text("I miei attrezzi")
                } footer: {
                    Text("Servono al filtro «I miei attrezzi» della Libreria e al dettaglio delle schede, che segna le voci da fare con un attrezzo che non hai.")
                }

                Section("Promemoria") {
                    Button {
                        showReminders = true
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: "bell.badge")
                                .font(.subheadline)
                                .foregroundStyle(Palette.accent)
                                .frame(width: 26)

                            VStack(alignment: .leading, spacing: 2) {
                                Text("Promemoria di allenamento")
                                    .font(.subheadline)
                                    .foregroundStyle(.primary)
                                Text(reminderSummary)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }

                            Spacer()

                            Image(systemName: "chevron.right")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.tertiary)
                        }
                    }
                }

                Section {
                    Toggle("Promemoria della scheda del giorno", isOn: $programReminder)

                    if programReminder {
                        DatePicker("Orario", selection: programReminderTime, displayedComponents: .hourAndMinute)
                    }
                } header: {
                    Text("Giorni di allenamento")
                } footer: {
                    Text("Un avviso alle \(programReminderTimeText) nei giorni del programma, con la scheda del giorno («Oggi: Core solido · 28 min»); nei giorni di riposo non arriva niente.")
                }

                Section("Backup") {
                    Button {
                        showBackup = true
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: "archivebox")
                                .font(.subheadline)
                                .foregroundStyle(Palette.accent)
                                .frame(width: 26)

                            VStack(alignment: .leading, spacing: 2) {
                                Text("Backup completo")
                                    .font(.subheadline)
                                    .foregroundStyle(.primary)
                                Text("Esporta o ripristina esercizi, schede e storico")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }

                            Spacer()

                            Image(systemName: "chevron.right")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.tertiary)
                        }
                    }
                }

                Section("Integrazioni") {
                    NavigationLink {
                        IntegrationsView()
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: "heart.text.square")
                                .font(.subheadline)
                                .foregroundStyle(Palette.accent)
                                .frame(width: 26)

                            VStack(alignment: .leading, spacing: 2) {
                                Text("Integrazioni")
                                    .font(.subheadline)
                                    .foregroundStyle(.primary)
                                Text("Apple Salute, carico e prossima seduta")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }

                            Spacer()

                            Image(systemName: "chevron.right")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.tertiary)
                        }
                    }
                }

                Section {
                    Button(role: .destructive) {
                        showDeleteAll = true
                    } label: {
                        Label("Elimina tutti i dati", systemImage: "trash")
                    }
                } header: {
                    Text("Dati")
                } footer: {
                    Text("Cancella schede, storico, misure e foto da questo telefono e dal database privato di iCloud; la libreria degli esercizi e le schede predefinite vengono ricreate subito dopo.")
                }

                Section("iCloud") {
                    HStack(alignment: .top, spacing: 12) {
                        Image(systemName: syncSymbol)
                            .font(.title3)
                            .foregroundStyle(syncTint)
                            .frame(width: 26)

                        VStack(alignment: .leading, spacing: 3) {
                            Text(syncTitle)
                                .font(.subheadline.weight(.semibold))
                            Text(syncMessage)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .padding(.vertical, 2)

                    Text("Libreria, esercizi personali, schede e storico si sincronizzano con il tuo database privato di iCloud.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                Section {
                    if let asideNote {
                        Text(asideNote)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    if CloudSync.hasAsideStore() {
                        Button {
                            asideNote = CloudSync.restoreAside().map { name in
                                "Ho rimesso «\(name)» al suo posto: chiudi e riapri l'app per rivedere i dati."
                            } ?? "Non riesco a rimettere l'archivio al suo posto."
                        } label: {
                            Label("Ripristina l'archivio messo da parte", systemImage: "arrow.uturn.backward")
                        }

                        Text("Quando l'archivio non si apre, l'app lo mette da parte e ne crea uno nuovo: qui lo rimetti al suo posto, e vale al prossimo avvio.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    } else {
                        Text("Non c'è un archivio messo da parte.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                } header: {
                    Text("Archivio")
                }

                Section("Libreria") {
                    HStack {
                        Text("Esercizi")
                        Spacer()
                        Text("\(exercises.count)")
                            .foregroundStyle(.secondary)
                            .monospacedDigit()
                    }
                    .font(.footnote)

                    HStack {
                        Text("Schede")
                        Spacer()
                        Text("\(workouts.count)")
                            .foregroundStyle(.secondary)
                            .monospacedDigit()
                    }
                    .font(.footnote)

                    Button {
                        let report = LibraryImporter.reload(context: modelContext)
                        libraryNote = LibraryImporter.lastProblem
                            ?? "Libreria ricaricata: \(report.exercises) esercizi e \(report.workouts) schede."
                    } label: {
                        Label("Ricarica la libreria", systemImage: "arrow.clockwise")
                    }

                    Button {
                        syncDemos()
                    } label: {
                        Label(
                            syncingDemos ? "Cerco le dimostrazioni…" : "Scarica le dimostrazioni",
                            systemImage: "photo.on.rectangle.angled"
                        )
                    }
                    .disabled(syncingDemos || exercises.isEmpty)

                    if let demoNote {
                        Text(demoNote)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    Text("Le dimostrazioni arrivano dal catalogo libero wger.de (CC BY-SA 4, con autore e fonte): restano nell'esercizio, una volta scaricate non serve internet.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)

                    if let libraryNote {
                        Text(libraryNote)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }

                Section("Informazioni") {
                    HStack {
                        Text("Versione")
                        Spacer()
                        Text(appVersion)
                            .foregroundStyle(.secondary)
                    }
                    .font(.footnote)

                    HStack {
                        Text("Build")
                        Spacer()
                        Text("\(updates.currentBuild)")
                            .foregroundStyle(.secondary)
                            .monospacedDigit()
                    }
                    .font(.footnote)

                    if updates.updateAvailable {
                        VStack(alignment: .leading, spacing: 6) {
                            Label("Build \(updates.latestBuild ?? 0) disponibile", systemImage: "arrow.down.circle")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(Palette.orange)

                            Text("Su GitHub c'è una versione più nuova: scarica l'IPA e installala sopra questa, schede e storico restano.")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)

                            if let link = updates.releaseURL, let url = URL(string: link) {
                                Link("Apri la release", destination: url)
                                    .font(.subheadline.weight(.semibold))
                            }
                        }
                        .padding(.vertical, 2)
                    }

                    Button {
                        Task { await updates.check(force: true) }
                    } label: {
                        HStack {
                            Label(
                                updates.isChecking ? "Controllo…" : "Controlla aggiornamenti",
                                systemImage: "arrow.triangle.2.circlepath"
                            )

                            Spacer()

                            if let date = updates.lastChecked {
                                Text(date.formatted(date: .abbreviated, time: .shortened))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                    .disabled(updates.isChecking)

                    if let error = updates.errorMessage {
                        Text(error)
                            .font(.footnote)
                            .foregroundStyle(Palette.orange)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    Text("Il controllo chiede a GitHub l'ultima release del repository pubblico, al massimo una volta al giorno: nessun account e nessun dato personale.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Section("Documentazione") {
                    documentRow(
                        "Note di ogni build",
                        "https://github.com/quadrellif90-collab/mobilita-e-core/blob/main/CHANGELOG.md"
                    )
                    documentRow(
                        "Installazione",
                        "https://github.com/quadrellif90-collab/mobilita-e-core/blob/main/Docs/Installazione.md"
                    )
                    documentRow(
                        "Repository su GitHub",
                        "https://github.com/quadrellif90-collab/mobilita-e-core"
                    )
                    documentRow(
                        "Segnala un problema",
                        "https://github.com/quadrellif90-collab/mobilita-e-core/issues/new"
                    )
                }
            }
            .navigationTitle("Impostazioni")
            .navigationBarTitleDisplayMode(.inline)
            .onAppear {
                updateProgramReminders()
            }
            .task {
                await updates.check()
            }
            .onChange(of: programReminder) { _, _ in
                updateProgramReminders()
            }
            .onChange(of: programReminderHour) { _, _ in
                updateProgramReminders()
            }
            .onChange(of: programReminderMinute) { _, _ in
                updateProgramReminders()
            }
            .onChange(of: workouts.count) { _, _ in
                updateProgramReminders()
            }
            .sheet(isPresented: $showReminders) {
                ReminderView()
            }
            .sheet(isPresented: $showBackup) {
                BackupView()
            }
            .fullScreenCover(isPresented: $showIntro) {
                OnboardingView(replay: true)
            }
            .confirmationDialog(
                "Eliminare tutti i dati?",
                isPresented: $showDeleteAll,
                titleVisibility: .visible
            ) {
                Button("Elimina tutto", role: .destructive) {
                    deleteAllData()
                }
                Button("Annulla", role: .cancel) { }
            } message: {
                Text("Schede, storico, misure e foto vengono cancellati da questo telefono e da iCloud. Non si può annullare.")
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Fatto") { dismiss() }
                }
            }
        }
    }
}
