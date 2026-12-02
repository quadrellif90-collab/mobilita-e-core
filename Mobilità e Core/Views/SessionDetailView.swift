//
//  SessionDetailView.swift
//  Mobilità e Core
//

import SwiftData
import SwiftUI

struct SessionDetailView: View {
    let session: WorkoutSession

    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Exercise.name) private var exercises: [Exercise]
    @Query private var workouts: [Workout]

    @State private var replayWorkout: Workout?
    @State private var showPlayer = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                header
                stats
                if session.hasFeedback {
                    feedbackCard
                }
                if session.hasPain {
                    painCard
                }
                entriesCard
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 28)
        }
        .background(Palette.background)
        .navigationTitle("Sessione")
        .navigationBarTitleDisplayMode(.inline)
        .safeAreaInset(edge: .bottom) { repeatBar }
        .fullScreenCover(isPresented: $showPlayer) {
            if let replayWorkout {
                PlayerView(workout: replayWorkout)
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                IconBadge(symbol: session.goal.symbol, tint: session.goal.tint, size: 50)
                VStack(alignment: .leading, spacing: 3) {
                    Text(session.goal.title.uppercased())
                        .font(.caption2.weight(.bold))
                        .kerning(0.8)
                        .foregroundStyle(session.goal.tint)
                    Text(session.workoutTitle)
                        .font(.title3.bold())
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer()
            }

            Text(session.startedAt.formatted(.dateTime.weekday(.wide).day().month(.wide).hour().minute()))
                .font(.subheadline)
                .foregroundStyle(.secondary)

            HStack(spacing: 8) {
                TagChip(text: session.durationSeconds.clockString, tint: session.goal.tint)
                TagChip(text: "\(session.completedSets) serie", tint: session.goal.tint)
                TagChip(text: "\(session.completedReps) rip", tint: session.goal.tint)
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private var stats: some View {
        HStack(spacing: 10) {
            StatTile(value: session.durationSeconds.clockString, label: "durata")
            StatTile(value: "\(session.completedSets)", label: "serie")
            StatTile(value: "\(session.completedReps)", label: "ripetizioni")
        }
    }

    private var feedbackCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                Text("Note e sensazioni")
                    .font(.headline)
                Spacer()
                if session.effort > 0 {
                    HStack(spacing: 4) {
                        Image(systemName: "flame")
                            .font(.caption2.weight(.bold))
                        Text("\(session.effort) di 10")
                            .font(.caption.weight(.semibold))
                            .monospacedDigit()
                    }
                    .foregroundStyle(Palette.orange)
                }
            }

            if let district = session.focusDistrict {
                TagChip(text: district.title, tint: Palette.teal)
            }

            if !session.note.isEmpty {
                Text(session.note)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private var painCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("Fastidio per distretto")
                    .font(.headline)
                Spacer()
                Image(systemName: "bandage")
                    .font(.caption)
                    .foregroundStyle(Palette.rose)
            }

            ForEach(painRows) { entry in
                HStack(spacing: 10) {
                    Text(entry.district.title)
                        .font(.subheadline.weight(.semibold))
                        .frame(width: 96, alignment: .leading)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)

                    GeometryReader { proxy in
                        ZStack(alignment: .leading) {
                            Capsule()
                                .fill(Color.primary.opacity(0.08))
                            Capsule()
                                .fill(PainScale.tint(for: entry.level))
                                .frame(width: max(6, proxy.size.width * Double(entry.level) / 10))
                        }
                    }
                    .frame(height: 8)

                    Text("\(entry.level)")
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                        .frame(width: 24, alignment: .trailing)
                }
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private var painRows: [PainEntry] {
        session.painEntries
            .filter { $0.level > 0 }
            .sorted { $0.level < $1.level }
    }

    private var entriesCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Esercizi")
                    .font(.headline)
                Spacer()
                if session.skippedSteps > 0 {
                    Text("\(session.skippedSteps) passaggi saltati")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }

            if session.entries.isEmpty {
                Text("In questa sessione non è stata completata nessuna serie.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(session.entries.enumerated()), id: \.element.id) { index, entry in
                        entryRow(entry)
                        if index < session.entries.count - 1 {
                            Divider()
                                .padding(.leading, 58)
                        }
                    }
                }
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private func entryRow(_ entry: ExerciseLog) -> some View {
        HStack(spacing: 12) {
            if let exercise = exercise(entry.exerciseID) {
                IconBadge(symbol: entry.symbol, tint: exercise.category.tint, size: 40)
            } else {
                IconBadge(symbol: entry.symbol, tint: Palette.accent, size: 40)
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(entry.name)
                    .font(.subheadline.weight(.semibold))
                Text(entry.detailText)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                if !entry.equipmentSummary.isEmpty {
                    Text("Attrezzi: \(entry.equipmentSummary)")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                if let weight = entry.weightText {
                    Text("Peso migliore: \(weight)")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }

            Spacer(minLength: 6)

            Menu {
                Button("Nessuno") {
                    setEffort(nil, for: entry)
                }

                Divider()

                ForEach(1...10, id: \.self) { value in
                    Button("\(value) di 10") {
                        setEffort(value, for: entry)
                    }
                }
            } label: {
                VStack(spacing: 1) {
                    Image(systemName: entry.effort == nil ? "flame" : "flame.fill")
                        .font(.caption2)
                    Text(entry.effort.map { "\($0)" } ?? "—")
                        .font(.caption2.weight(.semibold))
                        .monospacedDigit()
                }
                .foregroundStyle(entry.effort == nil ? Color.secondary : Palette.orange)
                .frame(width: 34, height: 34)
                .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            }
            .accessibilityLabel("Sforzo di \(entry.name)")
        }
        .padding(.vertical, 10)
    }

    /// Segna quanto è stato duro un esercizio: serve al consiglio della prossima volta.
    private func setEffort(_ effort: Int?, for entry: ExerciseLog) {
        var entries = session.entries
        guard let index = entries.firstIndex(where: { $0.exerciseID == entry.exerciseID }) else { return }

        entries[index].effort = effort
        session.entries = entries
        try? modelContext.save()
    }

    // MARK: - Ripetizione

    @ViewBuilder
    private var repeatBar: some View {
        if canRepeat {
            VStack(spacing: 8) {
                Button {
                    repeatSession()
                } label: {
                    Label("Ripeti sessione", systemImage: "arrow.clockwise")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 4)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .buttonBorderShape(.capsule)
                .tint(session.goal.tint)

                Text("Stessi esercizi, parametri, attrezzi e recuperi · la nuova sessione finisce nello storico")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            .padding(.horizontal, 20)
            .padding(.top, 10)
            .padding(.bottom, 6)
            .background(.bar)
        }
    }

    private var canRepeat: Bool {
        !replayBlocks().isEmpty
    }

    private var sourceWorkout: Workout? {
        workouts.first { $0.uid == session.workoutID }
    }

    private var sourceBlocks: [String: BlockPlan] {
        var blocks: [String: BlockPlan] = [:]
        for block in sourceWorkout?.blocks ?? [] {
            blocks[block.exerciseID] = block
        }
        return blocks
    }

    private func exercise(_ id: String) -> Exercise? {
        exercises.first { $0.uid == id }
    }

    /// I blocchi della sessione da ripetere: i valori fatti quella volta,
    /// con fase e recupero della scheda originale quando esiste ancora.
    private func replayBlocks() -> [BlockPlan] {
        guard !session.entries.isEmpty else {
            return sourceWorkout?.blocks ?? []
        }

        let source = sourceBlocks

        return session.entries.map { entry in
            let block = source[entry.exerciseID]
            let library = exercise(entry.exerciseID)
            let sets = max(1, entry.sets)
            let usesReps = entry.reps > 0
            let lastLog = entry.setLogs.last

            return BlockPlan(
                phase: block?.phase ?? .lavoro,
                exerciseID: entry.exerciseID,
                name: entry.name,
                symbol: entry.symbol,
                district: block?.district ?? library?.district ?? .fullBody,
                mode: usesReps ? .reps : .durata,
                sets: sets,
                reps: usesReps ? max(1, entry.reps / sets) : 0,
                workSeconds: usesReps ? 0 : max(5, entry.seconds / sets),
                restSeconds: block?.restSeconds ?? library?.defaultRest ?? 20,
                equipment: lastLog?.equipment ?? block?.equipment ?? .corpoLibero,
                weightKg: lastLog?.weightKg ?? block?.weightKg ?? 0,
                notes: block?.notes ?? ""
            )
        }
    }

    private func repeatSession() {
        let blocks = replayBlocks()
        guard !blocks.isEmpty else { return }

        replayWorkout = Workout(
            title: session.workoutTitle,
            subtitle: "Ripetuta il \(Date().formatted(.dateTime.day().month(.wide)))",
            focus: session.goal.tagline,
            goal: session.goal,
            isPreset: false,
            blocks: blocks
        )
        showPlayer = true
    }
}
