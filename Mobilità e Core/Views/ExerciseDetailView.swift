//
//  ExerciseDetailView.swift
//  Mobilità e Core
//

import Charts
import SwiftData
import SwiftUI

struct ExerciseDetailView: View {
    let exercise: Exercise

    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Environment(\.modelContext) private var modelContext
    @State private var showEditor = false
    @State private var confirmDelete = false
    @State private var demo: RemoteDemo?
    @State private var demoSearching = false
    @State private var demoMissed = false
    @State private var demoSaved = false
    @State private var demoVideo: RemoteDemo?

    @Query(sort: \WorkoutSession.startedAt, order: .reverse) private var sessions: [WorkoutSession]
    @Query private var workouts: [Workout]
    @State private var appliedNote: String?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                header
                mediaSection
                youtubeSection
                videoSection
                parameters
                movementsCard
                progressCard
                nextTimeCard
                instructions
                techniqueCard
                goals
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 28)
        }
        .background(Palette.background)
        .navigationTitle("Esercizio")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                NavigationLink {
                    ExerciseComparisonView(initialFirst: exercise)
                } label: {
                    Image(systemName: "arrow.left.and.right")
                }
                .accessibilityLabel("Confronta con un altro esercizio")
            }

            if exercise.isCustom {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Button {
                            showEditor = true
                        } label: {
                            Label("Modifica esercizio", systemImage: "slider.horizontal.3")
                        }
                        Button(role: .destructive) {
                            confirmDelete = true
                        } label: {
                            Label("Elimina esercizio", systemImage: "trash")
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                }
            }

            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    withAnimation(.snappy) {
                        exercise.isFavorite.toggle()
                    }
                    try? modelContext.save()
                } label: {
                    Image(systemName: exercise.isFavorite ? "star.fill" : "star")
                        .foregroundStyle(exercise.isFavorite ? Palette.amber : Color.secondary)
                }
                .accessibilityLabel(exercise.isFavorite ? "Rimuovi dai preferiti" : "Aggiungi ai preferiti")
            }
        }
        .sheet(isPresented: $showEditor) {
            ExerciseEditorView(exercise: exercise)
        }
        .sheet(item: $demoVideo) { demo in
            if let url = demo.video {
                RemoteVideoView(url: url)
                    .ignoresSafeArea()
            }
        }
        .confirmationDialog("Eliminare questo esercizio?", isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("Elimina", role: .destructive) { deleteExercise() }
            Button("Annulla", role: .cancel) { }
        } message: {
            Text("L'esercizio sparisce dalla libreria. Le schede che lo usano restano invariate.")
        }
    }

    private var mediaSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("GIF di esecuzione")
                    .font(.headline)
                Spacer()
                if exercise.hasMedia {
                    TagChip(text: "GIF", tint: Palette.accent)
                }
            }

            ExerciseMediaView(exercise: exercise, height: 180)

            Text("Scegli una GIF dal dispositivo, oppure incolla il link di una GIF animata: resta nell'esercizio e si vede anche nel player.")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            GifPickerField(gifData: gifBinding)

            GifLinkField(gifData: gifBinding)

            demoCard
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    /// La dimostrazione online: si cerca nella banca dati libera, senza caricare niente.
    private var demoCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .font(.subheadline)
                    .foregroundStyle(Palette.accent)

                Text("Dimostrazione online")
                    .font(.subheadline.weight(.semibold))

                Spacer(minLength: 0)

                if demo != nil {
                    TagChip(text: "CC BY-SA", tint: Palette.green)
                }
            }

            Text("La cerco in una banca dati libera (wger.de, licenza CC BY-SA) e, se non c'è, su YouTube: non devi caricare niente. Immagine e video arrivano da internet e restano nell'esercizio solo se li salvi.")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            if demoSearching {
                VStack(alignment: .leading, spacing: 6) {
                    ProgressView(value: library.progress)
                        .tint(Palette.accent)

                    Text("Scarico il catalogo delle dimostrazioni, una volta sola: \(Int(library.progress * 100)) per cento.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            } else {
                Button {
                    searchDemo()
                } label: {
                    Label("Cerca la dimostrazione", systemImage: "sparkle.magnifyingglass")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .buttonBorderShape(.capsule)
                .tint(Palette.accent)
            }

            if let demo {
                demoView(demo)
            } else if demoMissed {
                Text("Non ho trovato una dimostrazione con questo nome: la cerco su YouTube.")
                    .font(.footnote)
                    .foregroundStyle(Palette.orange)
                    .fixedSize(horizontal: false, vertical: true)

                Button {
                    if let url = YouTubeLink.searchURL(query: exercise.name) {
                        openURL(url)
                    }
                } label: {
                    Label("Cerca su YouTube", systemImage: "play.rectangle")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .controlSize(.large)
                .buttonBorderShape(.capsule)
                .tint(Palette.accent)
            }

            if let message = library.errorMessage {
                Text(message)
                    .font(.footnote)
                    .foregroundStyle(Palette.orange)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.inset, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    /// L'immagine trovata, con l'attribuzione che la licenza richiede.
    private func demoView(_ demo: RemoteDemo) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            AsyncImage(url: demo.image) { phase in
                switch phase {
                case .success(let image):
                    image
                        .resizable()
                        .scaledToFit()
                case .failure:
                    Color.clear.frame(height: 120)
                default:
                    ProgressView()
                        .frame(maxWidth: .infinity, minHeight: 120)
                }
            }
            .frame(maxWidth: .infinity)
            .background(Color.black.opacity(0.04), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

            Text("\(demo.name) · \(demo.credit)")
                .font(.caption2)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: 8) {
                if demo.video != nil {
                    Button {
                        demoVideo = demo
                    } label: {
                        Label("Guarda il video", systemImage: "play.fill")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.large)
                    .buttonBorderShape(.capsule)
                    .tint(Palette.accent)
                }

                if demo.image != nil {
                    Button {
                        saveDemo(demo)
                    } label: {
                        Label(
                            demoSaved ? "Salvata" : "Salva nell'esercizio",
                            systemImage: demoSaved ? "checkmark" : "square.and.arrow.down"
                        )
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.large)
                    .buttonBorderShape(.capsule)
                    .tint(Palette.accent)
                    .disabled(demoSaved)
                }
            }

            if let page = demo.page {
                Button("Apri su wger.de") { openURL(page) }
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var library: DemoLibrary {
        DemoLibrary.shared
    }

    /// Cerca la dimostrazione per nome nella banca dati libera.
    private func searchDemo() {
        demoSearching = true
        demoMissed = false
        demoSaved = false
        demo = nil

        Task {
            let found = await library.find(exercise.name)
            demo = found
            demoMissed = found == nil
            demoSearching = false
        }
    }

    /// Salva l'immagine trovata nell'esercizio, così resta anche senza internet.
    private func saveDemo(_ demo: RemoteDemo) {
        guard let url = demo.image else { return }

        Task {
            guard let (data, _) = try? await URLSession.shared.data(from: url) else { return }

            exercise.gifData = data
            ExerciseImageCache.clear(uid: exercise.uid)
            try? modelContext.save()
            demoSaved = true
        }
    }

    private var gifBinding: Binding<Data?> {
        Binding(
            get: { exercise.gifData },
            set: { newValue in
                exercise.gifData = newValue
                ExerciseImageCache.clear(uid: exercise.uid)
                try? modelContext.save()
            }
        )
    }

    private func deleteExercise() {
        modelContext.delete(exercise)
        try? modelContext.save()
        dismiss()
    }

    private var header: some View {
        HStack(spacing: 14) {
            IconBadge(symbol: exercise.symbol, tint: exercise.category.tint, size: 58)
            VStack(alignment: .leading, spacing: 6) {
                Text(exercise.name)
                    .font(.title3.bold())
                    .fixedSize(horizontal: false, vertical: true)
                Text(exercise.subtitleText)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                if exercise.isCustom {
                    TagChip(text: "Personalizzato", tint: Palette.orange)
                }
            }
            Spacer()
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    // MARK: - YouTube

    private var youtubeSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Video da YouTube")
                    .font(.headline)

                Spacer()

                if exercise.hasYouTube {
                    TagChip(text: "YOUTUBE", tint: Palette.red)
                }
            }

            if let videoID = exercise.youtubeID {
                YouTubeVideoView(videoID: videoID)
                    .id(exercise.uid)
            } else {
                Text("Incolla il link del video: qui compare la copertina e si guarda dentro l'app.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            YouTubeLinkField(link: youtubeBinding)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private var youtubeBinding: Binding<String> {
        Binding(
            get: { exercise.youtubeURLString },
            set: { newValue in
                exercise.youtubeURLString = newValue
                try? modelContext.save()
            }
        )
    }

    private var videoSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Video dal dispositivo")
                    .font(.headline)
                Spacer()
                if exercise.hasVideo {
                    TagChip(text: "VIDEO", tint: Palette.accent)
                }
            }

            if exercise.hasVideo {
                ExerciseVideoView(exercise: exercise, height: 200)
                    .id(exercise.uid)
            }

            VideoPickerField(videoData: videoBinding)

            if exercise.hasVideo {
                NavigationLink {
                    TechniqueCompareView(exercise: exercise)
                } label: {
                    Label("Confronta con la dimostrazione", systemImage: "rectangle.split.2x1")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .controlSize(.large)
                .buttonBorderShape(.capsule)
                .tint(Palette.accent)
            }

            Text("Facoltativo: serve per un filmato tuo salvato su File, in alternativa alla GIF o al link di YouTube.")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private var videoBinding: Binding<Data?> {
        Binding(
            get: { exercise.videoData },
            set: { newValue in
                exercise.videoData = newValue
                ExerciseVideoCache.clear(uid: exercise.uid)
                try? modelContext.save()
            }
        )
    }

    private var parameters: some View {
        VStack(spacing: 0) {
            row(title: "Modalità", value: exercise.mode.title, icon: exercise.mode.symbol)
            Divider().padding(.leading, 40)
            row(
                title: "Target",
                value: exercise.mode == .reps ? "\(exercise.defaultReps) ripetizioni" : "\(exercise.defaultSeconds) secondi",
                icon: "target"
            )
            Divider().padding(.leading, 40)
            row(title: "Recupero", value: "\(exercise.defaultRest) secondi", icon: "hourglass")
        }
        .padding(.horizontal, 14)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    // MARK: - Progressi

    private var progress: ExerciseProgress? {
        SessionAnalytics.progress(for: exercise, sessions: sessions)
    }

    // MARK: - Tecnica

    private var techniqueCard: some View {
        let guidance = ExerciseGuidancePlanner.guidance(for: exercise)

        return VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 8) {
                Text("Tecnica")
                    .font(.headline)

                Spacer(minLength: 0)

                if guidance.isGeneric {
                    TagChip(text: "INDICAZIONI GENERALI", tint: Palette.amber)
                }
            }

            VStack(alignment: .leading, spacing: 10) {
                ForEach(Array(guidance.steps.enumerated()), id: \.offset) { index, step in
                    HStack(alignment: .top, spacing: 10) {
                        Text("\(index + 1)")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(Palette.accent)
                            .monospacedDigit()
                            .frame(width: 20, height: 20)
                            .background(Palette.accent.opacity(0.12), in: Circle())

                        Text(step)
                            .font(.subheadline)
                            .foregroundStyle(.primary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }

            Divider()

            VStack(alignment: .leading, spacing: 8) {
                Text("Errori comuni")
                    .font(.subheadline.weight(.semibold))

                ForEach(Array(guidance.mistakes.enumerated()), id: \.offset) { _, mistake in
                    Label {
                        Text(mistake)
                            .fixedSize(horizontal: false, vertical: true)
                    } icon: {
                        Image(systemName: "exclamationmark.triangle")
                    }
                    .font(.footnote)
                    .foregroundStyle(Palette.orange)
                }
            }

            Label {
                Text(guidance.breathing)
                    .fixedSize(horizontal: false, vertical: true)
            } icon: {
                Image(systemName: "wind")
            }
            .font(.footnote)
            .foregroundStyle(.secondary)

            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "arrow.down.right")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(Palette.green)
                        .frame(width: 18)

                    Text(guidance.easier)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "arrow.up.right")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(Palette.orange)
                        .frame(width: 18)

                    Text(guidance.harder)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            if guidance.isGeneric {
                Text("Indicazioni generali della categoria: la tecnica si affina con qualcuno che ti guarda, e con il fastidio ci si ferma.")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                Text("I passi e gli errori vengono dall'esercizio: puoi cambiarli dall'editor.")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    // MARK: - Movimento

    @ViewBuilder
    private var movementsCard: some View {
        if !exercise.movements.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 8) {
                    Image(systemName: "arrow.triangle.2.circlepath")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(Palette.teal)

                    Text("Movimento")
                        .font(.headline)

                    Spacer(minLength: 0)
                }

                FlowLayout(spacing: 6) {
                    ForEach(MovementType.allCases.filter { exercise.movements.contains($0) }) { type in
                        TagChip(text: type.title, tint: type.tint)
                    }
                }

                Text("Un fisioterapista può indicare questi movimenti da fare o da evitare nel Profilo.")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Palette.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
    }

    // MARK: - La prossima volta

    private var progressionAdvice: ProgressionAdvice? {
        guard let progress = self.progress else { return nil }
        return ProgressionPlanner.advice(for: exercise, progress: progress, effort: lastEffort)
    }

    /// Lo sforzo dell'ultima sessione che ha fatto questo esercizio: prima
    /// quello segnato sull'esercizio, poi quello della sessione.
    private var lastEffort: Int? {
        let latest = sessions.first { session in
            session.entries.contains { $0.exerciseID == exercise.uid }
        }

        guard let latest else { return nil }

        if let precise = latest.entries.first(where: { $0.exerciseID == exercise.uid })?.effort, precise > 0 {
            return precise
        }

        return latest.effort > 0 ? latest.effort : nil
    }

    /// I giorni della settimana in cui è previsto questo esercizio.
    private var plannedDays: [Int] {
        let program = WeeklyProgram.load()
        var days: [Int] = []

        for (day, uid) in program {
            guard
                let workout = workouts.first(where: { $0.uid == uid }),
                workout.blocks.contains(where: { $0.exerciseID == exercise.uid })
            else { continue }

            days.append(day)
        }

        return days.sorted()
    }

    /// Scrive serie, target e recupero nelle schede della settimana.
    private func applyAdvice(_ advice: ProgressionAdvice) {
        let program = WeeklyProgram.load()
        var changed = 0

        for uid in Set(program.values) {
            guard let workout = workouts.first(where: { $0.uid == uid }) else { continue }

            var blocks = workout.blocks
            var touched = false

            for index in blocks.indices where blocks[index].exerciseID == exercise.uid {
                blocks[index] = ProgressionPlanner.apply(advice, to: blocks[index])
                touched = true
            }

            guard touched else { continue }

            workout.blocks = blocks
            workout.updatedAt = Date()
            changed += 1
        }

        guard changed > 0 else {
            appliedNote = "Nessuna scheda della settimana usa questo esercizio."
            return
        }

        try? modelContext.save()
        TodayWidgetStore.update(workouts: workouts, program: program, sessions: sessions)

        appliedNote = changed == 1
            ? "Scheda aggiornata: \(advice.sets) serie, \(advice.target) \(exercise.mode == .reps ? "ripetizioni" : "secondi")."
            : "\(changed) schede aggiornate."
    }

    private func adviceTint(_ advice: ProgressionAdvice) -> Color {
        switch advice.kind {
        case .increase: return Palette.green
        case .hold: return Palette.amber
        case .reduce: return Palette.orange
        }
    }

    private var nextTimeCard: some View {
        Group {
            if let advice = progressionAdvice {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 12) {
                        IconBadge(symbol: advice.symbol, tint: adviceTint(advice), size: 38)

                        VStack(alignment: .leading, spacing: 2) {
                            Text("La prossima volta")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Text(advice.title)
                                .font(.headline)
                        }

                        Spacer(minLength: 0)
                    }

                    Text(advice.detail)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)

                    if let load = advice.loadText {
                        Label(load, systemImage: "scalemass")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Palette.accent)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    if !plannedDays.isEmpty {
                        Button {
                            applyAdvice(advice)
                        } label: {
                            Label("Applica alla settimana", systemImage: "calendar.badge.plus")
                                .font(.subheadline.weight(.semibold))
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.large)
                        .buttonBorderShape(.capsule)
                        .tint(Palette.accent)

                        Text(
                            plannedDays.count == 1
                                ? "Aggiorna la scheda del giorno in cui lo fai."
                                : "Aggiorna le \(plannedDays.count) schede della settimana in cui lo fai."
                        )
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                        .fixedSize(horizontal: false, vertical: true)
                    }

                    if let appliedNote {
                        Label(appliedNote, systemImage: "checkmark.circle")
                            .font(.footnote)
                            .foregroundStyle(Palette.green)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    Text("Il consiglio viene dalle ultime volte e dallo sforzo segnato a fine sessione: non è un obbligo.")
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(18)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Palette.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            }
        }
    }

    private var progressCard: some View {
        let progress = self.progress

        return VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text("I tuoi progressi")
                    .font(.headline)

                Spacer(minLength: 0)

                if let progress {
                    Text(progress.isDuration ? "secondi per volta" : "ripetizioni per volta")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            if let progress {
                progressChart(progress)

                HStack(spacing: 10) {
                    StatTile(value: progress.bestText, label: "meglio", tint: Palette.accent)

                    StatTile(
                        value: progress.totalText,
                        label: progress.isDuration ? "tempo totale" : "totale",
                        tint: .primary
                    )

                    StatTile(
                        value: progress.changeText,
                        label: "\(progress.unit) sull'ultima",
                        tint: changeTint(progress)
                    )
                }

                Text(progressFooter(progress))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                Text("Fai questo esercizio in una scheda: qui trovi l'andamento delle ultime otto volte, il meglio, il totale e la variazione rispetto alla volta precedente.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private func progressChart(_ progress: ExerciseProgress) -> some View {
        Chart {
            ForEach(Array(progress.attempts.enumerated()), id: \.offset) { index, attempt in
                BarMark(
                    x: .value("Volta", index),
                    y: .value("Valore", attempt.value)
                )
                .foregroundStyle(
                    index == progress.attempts.count - 1
                        ? Palette.accent
                        : Palette.accent.opacity(0.28)
                )
                .cornerRadius(4)
                .annotation(position: .top, spacing: 3) {
                    Text(valueLabel(attempt.value, isDuration: progress.isDuration))
                        .font(.system(size: 9, weight: .semibold))
                        .foregroundStyle(.secondary)
                }
            }
        }
        .chartXAxis(.hidden)
        .chartYAxis {
            AxisMarks(position: .leading) { _ in
                AxisGridLine()
                    .foregroundStyle(Color.primary.opacity(0.06))
                AxisValueLabel()
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(height: 150)
        .padding(.top, 8)
    }

    private func valueLabel(_ value: Int, isDuration: Bool) -> String {
        guard isDuration else { return "\(value)" }
        return value >= 60 ? value.clockString : "\(value)s"
    }

    private func changeTint(_ progress: ExerciseProgress) -> Color {
        guard let change = progress.change else { return .secondary }
        if change > 0 { return Palette.green }
        if change < 0 { return Palette.orange }
        return .secondary
    }

    private func progressFooter(_ progress: ExerciseProgress) -> String {
        let shown = progress.attempts.count
        var parts: [String] = []

        if shown < progress.count {
            parts.append("Ultime \(shown) delle \(progress.count) volte in storico")
        } else if progress.count == 1 {
            parts.append("Una volta in storico")
        } else {
            parts.append("\(progress.count) volte in storico")
        }

        if let first = progress.firstDateText, let last = progress.lastDateText {
            parts.append(first == last ? first : "dal \(first) al \(last)")
        }

        return parts.joined(separator: " · ")
    }

    private var instructions: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Come si esegue")
                .font(.headline)
            Text(exercise.instructions)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private var goals: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("A cosa serve")
                .font(.headline)

            Text(exercise.district.title)
                .font(.subheadline)
                .foregroundStyle(.secondary)

            if exercise.goals.isEmpty {
                Text("Nessun obiettivo associato.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                Text(exercise.goals.map(\.title).joined(separator: " · "))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private func row(title: String, value: String, icon: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.footnote)
                .foregroundStyle(Palette.accent)
                .frame(width: 24)
            Text(title)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
                .font(.subheadline.weight(.semibold))
        }
        .padding(.vertical, 12)
    }
}
