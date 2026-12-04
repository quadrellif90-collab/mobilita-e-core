//
//  SessionDetailView.swift
//  Mobilità e Core
//

import SwiftData
import SwiftUI
import UIKit

struct SessionDetailView: View {
    let session: WorkoutSession

    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Exercise.name) private var exercises: [Exercise]
    @Query private var workouts: [Workout]

    @State private var replayWorkout: Workout?
    @State private var showPlayer = false
    @State private var shareItem: SessionShare?
    @State private var showCheckin = false
    @State private var checkinSaved = false
    @State private var pendingReplay: Workout?

    private struct SessionShare: Identifiable {
        let id = UUID()
        let items: [Any]
    }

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
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    shareImage()
                } label: {
                    Image(systemName: "square.and.arrow.up")
                }
                .accessibilityLabel("Condividi la sessione")
            }
        }
        .safeAreaInset(edge: .bottom) { repeatBar }
        .sheet(item: $shareItem) { item in
            ShareSheet(items: item.items)
        }
        .fullScreenCover(isPresented: $showPlayer) {
            if let replayWorkout {
                PlayerView(workout: replayWorkout)
            }
        }
        .sheet(isPresented: $showCheckin, onDismiss: checkinClosed) {
            NavigationStack {
                DailyCheckinView { _ in
                    checkinSaved = true
                    showCheckin = false
                }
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
                if let oneMax = entry.oneMaxText {
                    Text(oneMax)
                        .font(.caption2)
                        .foregroundStyle(Palette.accent)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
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

        let workout = Workout(
            title: session.workoutTitle,
            subtitle: "Ripetuta il \(Date().formatted(.dateTime.day().month(.wide)))",
            focus: session.goal.tagline,
            goal: session.goal,
            isPreset: false,
            blocks: blocks
        )

        guard DailyCheckin.load() == nil else {
            start(workout)
            return
        }

        pendingReplay = workout
        showCheckin = true
    }

    /// Parte con la ripetizione adatta a come stai oggi.
    private func start(_ workout: Workout) {
        let adapted = DailyCheckin.load()?.session(for: workout, exercises: exercises)
            ?? .full(workout)

        replayWorkout = adapted.workout
        showPlayer = true
    }

    /// Il questionario si è chiuso: si parte con la seduta adatta a oggi.
    private func checkinClosed() {
        guard checkinSaved else {
            pendingReplay = nil
            return
        }

        checkinSaved = false

        guard let workout = pendingReplay else { return }
        pendingReplay = nil
        start(workout)
    }

    // MARK: - Condivisione

    /// Disegna il riquadro della sessione e lo salva come immagine.
    private func shareImage() {
        let card = SessionShareCard(session: session)
            .frame(width: 360)

        let renderer = ImageRenderer(content: card)
        renderer.scale = 3

        guard let image = renderer.uiImage, let data = image.pngData() else { return }

        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("MobilitaECore-Sessione.png")

        do {
            try data.write(to: url, options: .atomic)
            shareItem = SessionShare(items: [url])
        } catch {
            shareItem = SessionShare(items: [summaryText])
        }
    }

    /// Il testo di riserva, se l'immagine non si può salvare.
    private var summaryText: String {
        let minutes = max(1, session.durationSeconds / 60)
        let date = session.startedAt.formatted(date: .abbreviated, time: .shortened)
        var lines = [
            "Mobilità e Core · \(session.workoutTitle)",
            "\(date) · \(minutes) min · \(session.completedSets) serie"
        ]

        for entry in session.entries {
            lines.append("\(entry.name): \(entry.detailText)")
        }

        return lines.joined(separator: "\n")
    }
}

/// Il riquadro della sessione da condividere come immagine.
private struct SessionShareCard: View {
    let session: WorkoutSession

    private var minutes: Int {
        max(1, session.durationSeconds / 60)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 8) {
                Image(systemName: session.goal.symbol)
                    .font(.subheadline)
                    .foregroundStyle(session.goal.tint)

                Text("SESSIONE")
                    .font(.caption.weight(.bold))
                    .kerning(1.2)
                    .foregroundStyle(session.goal.tint)

                Spacer(minLength: 0)

                Text("Mobilità e Core")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(session.workoutTitle)
                    .font(.system(size: 27, weight: .bold, design: .rounded))
                    .fixedSize(horizontal: false, vertical: true)

                Text(session.startedAt.formatted(date: .abbreviated, time: .shortened))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            HStack(spacing: 10) {
                stat("\(minutes)", "minuti")
                stat("\(session.completedSets)", "serie")
                stat("\(session.entries.count)", "esercizi")
            }

            if !session.entries.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(session.entries.prefix(5), id: \.id) { entry in
                        HStack(spacing: 6) {
                            Image(systemName: entry.symbol)
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                                .frame(width: 14)

                            Text(entry.name)
                                .font(.caption)
                                .lineLimit(1)

                            Spacer(minLength: 6)

                            Text(entry.detailText)
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }

            if let focus = session.focusDistrict {
                Text("Distretto più sollecitato: \(focus.title)")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(22)
        .background(Palette.background)
    }

    private func stat(_ value: String, _ label: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value)
                .font(.system(.title3, design: .rounded).weight(.bold))
                .foregroundStyle(session.goal.tint)
                .monospacedDigit()

            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}
