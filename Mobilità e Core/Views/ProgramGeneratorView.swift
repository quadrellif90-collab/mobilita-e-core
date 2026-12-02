//
//  ProgramGeneratorView.swift
//  Mobilità e Core
//

import SwiftData
import SwiftUI

/// Genera la settimana: obiettivo, giorni e minuti, con gli attrezzi che hai.
struct ProgramGeneratorView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    @Query(sort: \Exercise.name) private var exercises: [Exercise]

    @AppStorage(OwnedEquipment.key) private var ownedMask = OwnedEquipment.allMask

    @State private var goal: TrainingGoal = Profile.load().goal
    @State private var days = min(5, max(2, Profile.load().sessionsPerWeek))
    @State private var minutes = Profile.clampedMinutes(Profile.load().minutesPerSession)
    @State private var profile = Profile.load()
    @State private var plan: [GeneratedDay] = []
    @State private var startedWorkout: Workout?
    @State private var showPlayer = false
    @State private var showEmpty = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    formCard

                    if plan.isEmpty {
                        hintCard
                    } else {
                        planCard
                        actionsCard
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 28)
            }
            .background(Palette.background)
            .navigationTitle("Genera la settimana")
            .navigationBarTitleDisplayMode(.inline)
            .onAppear {
                profile = Profile.load()
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Annulla") { dismiss() }
                }
            }
            .fullScreenCover(isPresented: $showPlayer) {
                if let startedWorkout {
                    PlayerView(workout: startedWorkout)
                }
            }
            .alert("Nessun esercizio adatto", isPresented: $showEmpty) {
                Button("OK", role: .cancel) { }
            } message: {
                Text("Con gli attrezzi scelti non ci sono esercizi per questo obiettivo: aggiungi un attrezzo nelle impostazioni, togli un distretto da proteggere nel profilo o cambia obiettivo.")
            }
        }
    }

    // MARK: - Scelte

    private var profileText: String {
        var parts = [
            profile.level.title,
            "\(profile.sessionsPerWeek) giorni",
            "\(profile.minutesPerSession) min"
        ]
        if !profile.limitations.isEmpty {
            parts.append("da proteggere: \(profile.limitationsText)")
        }
        return parts.joined(separator: " · ")
    }

    private var formCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                IconBadge(symbol: "wand.and.stars", tint: Palette.indigo, size: 42)

                VStack(alignment: .leading, spacing: 2) {
                    Text("Componi la settimana")
                        .font(.title3.bold())
                    Text("Gli esercizi vengono dalla tua libreria")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer(minLength: 0)
            }

            NavigationLink {
                ProfileView()
            } label: {
                HStack(spacing: 10) {
                    IconBadge(symbol: "person.crop.circle", tint: Palette.indigo, size: 30)

                    VStack(alignment: .leading, spacing: 2) {
                        Text("Dal profilo")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.primary)
                        Text(profileText)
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

            Picker("Obiettivo", selection: $goal) {
                ForEach(TrainingGoal.allCases) { item in
                    Text(item.title).tag(item)
                }
            }
            .pickerStyle(.menu)

            Stepper("Giorni: \(days)", value: $days, in: 2...5)

            Picker("Minuti per seduta", selection: $minutes) {
                ForEach(ProgramGenerator.minuteOptions, id: \.self) { value in
                    Text("\(value) min").tag(value)
                }
            }
            .pickerStyle(.segmented)

            Text("Usa gli attrezzi scelti nelle impostazioni: se manca qualcosa, l'esercizio non entra nella settimana.")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            Button {
                generate()
            } label: {
                Label("Genera la settimana", systemImage: "wand.and.stars")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .buttonBorderShape(.capsule)
            .tint(Palette.accent)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private var hintCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Come funziona")
                .font(.headline)
            Text("Scegli obiettivo e minuti: la settimana usa esercizi diversi ogni giorno, serie ed esercizi che seguono l'esperienza del profilo e i recuperi dell'esercizio. Nessuna scheda viene salvata finché non premi «Salva come programma».")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    // MARK: - Piano

    private var planCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("La settimana")
                    .font(.headline)

                Spacer(minLength: 8)

                Text("\(plan.count) giorni · \(totalMinutes) min")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            VStack(spacing: 0) {
                ForEach(Array(plan.enumerated()), id: \.element.id) { index, day in
                    dayRow(day)

                    if index < plan.count - 1 {
                        Divider()
                            .padding(.leading, 46)
                    }
                }
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private func dayRow(_ day: GeneratedDay) -> some View {
        HStack(spacing: 12) {
            IconBadge(symbol: day.workout.goal.symbol, tint: day.workout.goal.tint, size: 34)

            VStack(alignment: .leading, spacing: 2) {
                Text(day.workout.title)
                    .font(.subheadline.weight(.semibold))
                Text(day.workout.focus)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
                Text("\(day.workout.exerciseCount) esercizi · circa \(day.workout.estimatedMinutes) min")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }

            Spacer(minLength: 0)
        }
        .padding(.vertical, 10)
    }

    private var totalMinutes: Int {
        plan.reduce(0) { $0 + $1.workout.estimatedMinutes }
    }

    // MARK: - Azioni

    private var actionsCard: some View {
        VStack(spacing: 10) {
            Button {
                startFirstDay()
            } label: {
                Label("Avvia il primo giorno", systemImage: "play.fill")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .buttonBorderShape(.capsule)
            .tint(Palette.accent)

            Button {
                saveProgram()
            } label: {
                Label("Salva come programma", systemImage: "calendar.badge.checkmark")
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .controlSize(.large)
            .buttonBorderShape(.capsule)
            .tint(Palette.accent)

            Text("Salvando, i giorni generati entrano nelle tue schede e diventano il programma settimanale da lunedì.")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private func generate() {
        let stored = profile
        let generated = ProgramGenerator.generate(
            goal: goal,
            days: days,
            minutes: minutes,
            exercises: exercises,
            ownedMask: ownedMask,
            level: stored.level,
            avoiding: stored.limitationsSet
        )

        withAnimation(.snappy) {
            plan = generated
        }

        showEmpty = generated.isEmpty
    }

    private func startFirstDay() {
        guard let first = plan.first else { return }
        startedWorkout = first.workout
        showPlayer = true
    }

    private func saveProgram() {
        guard !plan.isEmpty else { return }

        for day in plan {
            modelContext.insert(day.workout)
        }
        try? modelContext.save()

        var program: [Int: UUID] = [:]
        for day in plan {
            program[day.index] = day.workout.uid
        }
        WeeklyProgram.save(program)

        dismiss()
    }
}
