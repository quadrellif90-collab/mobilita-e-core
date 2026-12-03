//
//  OnboardingView.swift
//  Mobilità e Core
//

import SwiftData
import SwiftUI

/// Il primo avvio in cinque passi: profilo, attrezzi, protezione e prima
/// settimana. Nessun account, nessun server: tutto resta sul telefono.
struct OnboardingView: View {
    /// Vero quando i passi si riaprono dalle impostazioni: il profilo si salva,
    /// la settimana invece non viene toccata.
    let replay: Bool

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    @Query(sort: \Exercise.name) private var exercises: [Exercise]
    @Query private var workouts: [Workout]

    @AppStorage(OwnedEquipment.key) private var ownedMask = OwnedEquipment.allMask
    @AppStorage(Profile.onboardingKey) private var didComplete = false

    private let health = HealthStore.shared

    @State private var step = 0
    @State private var profile = Profile.load()
    @State private var busy = false
    @State private var showEmpty = false
    @State private var showPicker = false
    @State private var protectionSpots: Set<MuscleSpot> = []

    private let totalSteps = 5

    init(replay: Bool = false) {
        self.replay = replay
    }

    var body: some View {
        ZStack {
            Palette.background.ignoresSafeArea()

            VStack(spacing: 0) {
                header

                ScrollView {
                    content
                        .padding(.horizontal, 20)
                        .padding(.top, 4)
                        .padding(.bottom, 22)
                }

                footer
            }
        }
        .alert("Nessun esercizio adatto", isPresented: $showEmpty) {
            Button("Continua senza settimana") {
                finish(week: false)
            }
            Button("Torna indietro", role: .cancel) { }
        } message: {
            Text("Con gli attrezzi scelti non ci sono esercizi per questo obiettivo: cambia attrezzo qui, oppure genera la settimana più tardi da Schede.")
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
    }

    // MARK: - Testata e piede

    private var header: some View {
        VStack(spacing: 12) {
            HStack {
                Text("Passo \(step + 1) di \(totalSteps)")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)

                Spacer()

                Button(replay ? "Chiudi" : "Salta") {
                    skip()
                }
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Palette.accent)
            }

            HStack(spacing: 5) {
                ForEach(0..<totalSteps, id: \.self) { index in
                    Capsule()
                        .fill(index <= step ? Palette.accent : Palette.inset)
                        .frame(height: 4)
                }
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 16)
    }

    private var footer: some View {
        HStack(spacing: 10) {
            if step > 0 {
                Button {
                    withAnimation(.snappy) {
                        step -= 1
                    }
                } label: {
                    Text("Indietro")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .controlSize(.large)
                .buttonBorderShape(.capsule)
                .tint(Palette.accent)
            }

            Button {
                next()
            } label: {
                Text(primaryTitle)
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 4)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .buttonBorderShape(.capsule)
            .tint(Palette.accent)
            .disabled(busy)
        }
        .padding(.horizontal, 20)
        .padding(.top, 10)
        .padding(.bottom, 10)
    }

    private var primaryTitle: String {
        if step < totalSteps - 1 { return "Avanti" }
        return replay ? "Salva il profilo" : "Prepara la settimana"
    }

    // MARK: - Passi

    @ViewBuilder
    private var content: some View {
        switch step {
        case 0:
            welcomeCard
        case 1:
            trainingCard
        case 2:
            equipmentCard
        case 3:
            protectionCard
        default:
            readyCard
        }
    }

    private var welcomeCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            Image(systemName: "figure.flexibility")
                .font(.system(size: 44, weight: .semibold))
                .foregroundStyle(Palette.accent)

            VStack(alignment: .leading, spacing: 6) {
                Text("Mobilità e Core")
                    .font(.largeTitle.bold())
                Text("Mobilità, stabilità e recupero in sedute brevi, a casa o in palestra.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            VStack(spacing: 0) {
                pointRow(
                    symbol: "person.crop.circle.badge.checkmark",
                    tint: Palette.teal,
                    title: "Nessun account",
                    detail: "Non serve una registrazione e non c'è nessun server."
                )
                Divider()
                    .padding(.leading, 44)
                pointRow(
                    symbol: "iphone",
                    tint: Palette.indigo,
                    title: "I dati sul telefono",
                    detail: "Schede, storico e misure restano tuoi, con il database privato di iCloud."
                )
                Divider()
                    .padding(.leading, 44)
                pointRow(
                    symbol: "wifi.slash",
                    tint: Palette.orange,
                    title: "Funziona senza rete",
                    detail: "La libreria e i consigli sono calcolati sul dispositivo."
                )
            }
            .padding(16)
            .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))

            Text("In cinque passi prepari il profilo e la prima settimana; tutto si cambia dopo nelle impostazioni.")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var trainingCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            stepHeader(
                symbol: "figure.core.training",
                tint: Palette.orange,
                title: "Come ti alleni",
                detail: "Da qui partono il generatore della settimana e i consigli."
            )

            label("Obiettivo")

            FlowLayout(spacing: 8) {
                ForEach(TrainingGoal.allCases) { goal in
                    FilterChip(text: goal.title, isSelected: profile.goal == goal, tint: goal.tint) {
                        profile.goal = goal
                    }
                }
            }

            label("Esperienza")

            FlowLayout(spacing: 8) {
                ForEach(ExperienceLevel.allCases) { level in
                    FilterChip(text: level.title, isSelected: profile.level == level, tint: Palette.indigo) {
                        profile.level = level
                    }
                }
            }

            Stepper(
                "Giorni a settimana: \(profile.sessionsPerWeek)",
                value: $profile.sessionsPerWeek,
                in: 2...5
            )

            Picker("Minuti per seduta", selection: $profile.minutesPerSession) {
                ForEach(ProgramGenerator.minuteOptions, id: \.self) { value in
                    Text("\(value) min").tag(value)
                }
            }
            .pickerStyle(.segmented)

            Text(profile.level.detail)
                .font(.footnote)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private var equipmentCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            stepHeader(
                symbol: "dumbbell.fill",
                tint: Palette.blue,
                title: "Cosa hai a disposizione",
                detail: "Solo gli esercizi con questi attrezzi entrano nella settimana."
            )

            VStack(spacing: 0) {
                ForEach(Equipment.allCases) { equipment in
                    if equipment == .corpoLibero {
                        HStack(spacing: 12) {
                            Text(equipment.title)
                                .font(.subheadline)
                            Spacer(minLength: 8)
                            Text("Sempre")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                        .padding(.vertical, 10)
                    } else {
                        Toggle(equipment.title, isOn: equipmentBinding(for: equipment))
                            .font(.subheadline)
                            .padding(.vertical, 4)
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 4)
            .background(Palette.inset, in: RoundedRectangle(cornerRadius: 16, style: .continuous))

            Text("Il corpo libero c'è sempre. Se togli un attrezzo, gli esercizi che lo chiedono restano fuori dalla settimana e il dettaglio li segna come «da evitare».")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private var protectionCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            stepHeader(
                symbol: "shield.lefthalf.filled",
                tint: Palette.rose,
                title: "Cosa proteggere",
                detail: "Infortuni, fastidi o zone appena tornate: il generatore le evita."
            )

            Button {
                showPicker = true
            } label: {
                HStack(spacing: 10) {
                    IconBadge(symbol: "figure.stand", tint: Palette.rose, size: 30)

                    VStack(alignment: .leading, spacing: 2) {
                        Text("Scegli sulla figura")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.primary)
                        Text(profile.limitations.isEmpty
                            ? "Nessuna zona: tocca il corpo per sceglierla"
                            : "Da proteggere: \(profile.limitationsText)")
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

            Text(
                profile.limitations.isEmpty
                    ? "Nessun distretto scelto: la settimana usa tutti gli esercizi degli attrezzi che hai."
                    : "Da proteggere: \(profile.limitationsText)"
            )
            .font(.footnote)
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private var readyCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            stepHeader(
                symbol: "checkmark.seal",
                tint: Palette.green,
                title: "Quasi pronto",
                detail: "Un'ultima cosa: i dati di Apple Salute, se vuoi."
            )

            VStack(spacing: 0) {
                summaryRow("Obiettivo", profile.goal.title)
                Divider()
                summaryRow("Esperienza", profile.level.title)
                Divider()
                summaryRow("Giorni e minuti", "\(profile.sessionsPerWeek) giorni · \(profile.minutesPerSession) min")
                Divider()
                summaryRow("Attrezzi", equipmentText)
                Divider()
                summaryRow("Da proteggere", profile.limitations.isEmpty ? "Nessuno" : profile.limitationsText)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 4)
            .background(Palette.inset, in: RoundedRectangle(cornerRadius: 16, style: .continuous))

            if health.isAvailable {
                if health.isRequested {
                    Label(
                        "Apple Salute è collegato: i consigli tengono conto di sonno, variabilità e battito.",
                        systemImage: "checkmark.circle"
                    )
                    .font(.footnote)
                    .foregroundStyle(Palette.green)
                    .fixedSize(horizontal: false, vertical: true)
                } else {
                    Button {
                        Task { await health.requestAuthorization() }
                    } label: {
                        Label("Collega Apple Salute", systemImage: "heart")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.large)
                    .buttonBorderShape(.capsule)
                    .tint(Palette.accent)
                }

                Text("L'app legge battito a riposo, variabilità, sonno e allenamenti, e scrive ogni sessione in Salute come allenamento. I dati restano sul telefono.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                Text("Apple Salute non è disponibile su questo dispositivo: i consigli usano solo il tuo storico.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Text(
                replay
                    ? "Con «Salva il profilo» aggiorno obiettivo, esperienza, giorni, attrezzi e protezione: la settimana che hai non viene toccata."
                    : "Con «Prepara la settimana» salvo il profilo, compongo \(profile.sessionsPerWeek) giorni da \(profile.minutesPerSession) minuti e li metto in Schede e nel programma settimanale."
            )
            .font(.footnote)
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    // MARK: - Azioni

    private func next() {
        if step < totalSteps - 1 {
            withAnimation(.snappy) {
                step += 1
            }
            return
        }

        if replay {
            profile.save()
            dismiss()
            return
        }

        prepareWeek()
    }

    private func prepareWeek() {
        guard !busy else { return }
        busy = true

        profile.save()

        let generated = ProgramGenerator.generate(
            goal: profile.goal,
            days: profile.sessionsPerWeek,
            minutes: profile.minutesPerSession,
            exercises: exercises,
            ownedMask: ownedMask,
            level: profile.level,
            avoiding: profile.limitationsSet
        )

        guard !generated.isEmpty else {
            busy = false
            showEmpty = true
            return
        }

        finish(week: true, generated: generated)
    }

    /// Salva la settimana e chiude il primo avvio.
    private func finish(week: Bool, generated: [GeneratedDay] = []) {
        if week, !generated.isEmpty {
            for day in generated {
                modelContext.insert(day.workout)
            }
            try? modelContext.save()

            var program: [Int: UUID] = [:]
            for day in generated {
                program[day.index] = day.workout.uid
            }
            WeeklyProgram.save(program)

            let saved = workouts + generated.map(\.workout)
            TodayWidgetStore.update(workouts: saved, program: program, sessions: [])
        }

        busy = false
        didComplete = true
        dismiss()
    }

    private func skip() {
        profile.save()
        didComplete = true
        dismiss()
    }

    // MARK: - Piccole viste

    private func label(_ text: String) -> some View {
        Text(text)
            .font(.caption.weight(.semibold))
            .foregroundStyle(.secondary)
    }

    private func stepHeader(symbol: String, tint: Color, title: String, detail: String) -> some View {
        HStack(spacing: 12) {
            IconBadge(symbol: symbol, tint: tint, size: 42)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.title3.bold())
                Text(detail)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 0)
        }
    }

    private func pointRow(symbol: String, tint: Color, title: String, detail: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            IconBadge(symbol: symbol, tint: tint, size: 32)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                Text(detail)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 0)
        }
        .padding(.vertical, 8)
    }

    private func summaryRow(_ title: String, _ value: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Text(title)
                .font(.subheadline)
            Spacer(minLength: 8)
            Text(value)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.trailing)
        }
        .padding(.vertical, 9)
    }

    /// Gli attrezzi scelti, con il corpo libero sempre presente.
    private var equipmentText: String {
        let owned = Equipment.allCases.filter { OwnedEquipment.owns($0, mask: ownedMask) }
        return owned.map(\.title).joined(separator: ", ")
    }

    private func equipmentBinding(for equipment: Equipment) -> Binding<Bool> {
        Binding(
            get: { OwnedEquipment.owns(equipment, mask: ownedMask) },
            set: { isOn in
                let bit = 1 << OwnedEquipment.index(of: equipment)
                if isOn {
                    ownedMask |= bit
                } else {
                    ownedMask &= ~bit
                }
            }
        )
    }

    private func toggle(_ district: MuscleDistrict) {
        if let index = profile.limitations.firstIndex(of: district) {
            profile.limitations.remove(at: index)
        } else {
            profile.limitations.append(district)
        }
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
            get: { protectionSpots },
            set: { protectionSpots = $0 }
        )
    }
}
