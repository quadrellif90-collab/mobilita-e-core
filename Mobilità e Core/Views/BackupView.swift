//
//  BackupView.swift
//  Mobilità e Core
//

import SwiftData
import SwiftUI
import UniformTypeIdentifiers

struct BackupView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    @Query(sort: \Exercise.name) private var exercises: [Exercise]
    @Query private var workouts: [Workout]
    @Query(sort: \WorkoutSession.startedAt, order: .reverse) private var sessions: [WorkoutSession]

    @State private var mode: Backup.RestoreMode = .merge
    @State private var exportFile: ExportFile?
    @State private var showImporter = false
    @State private var pendingFile: BackupFile?
    @State private var showReplaceConfirm = false
    @State private var summary: String?
    @State private var errorMessage = ""
    @State private var showError = false

    private struct ExportFile: Identifiable {
        let url: URL
        var id: String { url.absoluteString }
    }

    private var customWorkouts: [Workout] {
        workouts
            .filter { !$0.isPreset }
            .sorted { $0.createdAt > $1.createdAt }
    }

    private var countsText: String {
        "\(exercises.count) esercizi · \(customWorkouts.count) schede · \(sessions.count) sessioni"
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    exportCard
                    restoreCard

                    if let summary {
                        summaryCard(summary)
                    }

                    infoCard
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 24)
            }
            .background(Palette.background)
            .navigationTitle("Backup")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        dismiss()
                    } label: {
                        Text("Annulla")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Palette.accent)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 6)
                            .background(Palette.accent.opacity(0.12), in: Capsule())
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        dismiss()
                    } label: {
                        Text("Fatto")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 6)
                            .background(Palette.accent, in: Capsule())
                    }
                }
            }
            .sheet(item: $exportFile) { file in
                ShareSheet(items: [file.url])
            }
            .fileImporter(
                isPresented: $showImporter,
                allowedContentTypes: [.json],
                allowsMultipleSelection: false
            ) { result in
                handleFile(result)
            }
            .confirmationDialog(
                "Sostituire tutti i dati?",
                isPresented: $showReplaceConfirm,
                titleVisibility: .visible
            ) {
                Button("Sostituisci tutto", role: .destructive) {
                    if let pendingFile {
                        apply(pendingFile, mode: .replace)
                    }
                    pendingFile = nil
                }
                Button("Annulla", role: .cancel) {
                    pendingFile = nil
                }
            } message: {
                Text("Esercizi, schede e storico attuali vengono eliminati e sostituiti da quelli del backup.")
            }
            .alert("Ripristino non riuscito", isPresented: $showError) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(errorMessage)
            }
        }
    }

    // MARK: - Esporta

    private var exportCard: some View {
        VStack(spacing: 14) {
            HStack(spacing: 14) {
                IconBadge(symbol: "archivebox", tint: Palette.accent, size: 52)

                VStack(alignment: .leading, spacing: 3) {
                    Text("Esporta")
                        .font(.title3.bold())
                    Text(countsText)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }

                Spacer(minLength: 6)

                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }

            Button {
                export()
            } label: {
                Text("Esporta backup")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 5)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .buttonBorderShape(.capsule)
            .tint(Palette.accent)
        }
        .padding(18)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    // MARK: - Ripristina

    private var restoreCard: some View {
        VStack(spacing: 0) {
            HStack(spacing: 14) {
                IconBadge(symbol: "arrow.down.to.line", tint: Palette.blue, size: 52)

                VStack(alignment: .leading, spacing: 3) {
                    Text("Ripristina")
                        .font(.title3.bold())
                    Text("Scegli un file di backup")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                Spacer(minLength: 0)
            }
            .padding(.bottom, 14)

            Divider()

            modeRow(.merge)

            Divider()

            modeRow(.replace)

            Button {
                showImporter = true
            } label: {
                Text("Scegli file")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 5)
            }
            .buttonStyle(.bordered)
            .controlSize(.large)
            .buttonBorderShape(.capsule)
            .tint(Palette.accent)
            .padding(.top, 14)
        }
        .padding(18)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private func modeRow(_ option: Backup.RestoreMode) -> some View {
        Button {
            mode = option
        } label: {
            HStack(spacing: 12) {
                Text(option.title)
                    .font(.body)
                    .foregroundStyle(.primary)

                Spacer()

                Image(systemName: mode == option ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(mode == option ? Palette.accent : Color.secondary.opacity(0.35))
            }
            .padding(.vertical, 12)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func summaryCard(_ text: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "checkmark.circle.fill")
                .font(.title3)
                .foregroundStyle(Palette.green)
                .frame(width: 26)

            Text(text)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            Spacer(minLength: 0)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private var infoCard: some View {
        HStack(alignment: .top, spacing: 12) {
            IconBadge(symbol: "icloud", tint: Palette.blue, size: 44)

            Text("Il backup resta sul tuo dispositivo o nell'iCloud.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            Spacer(minLength: 0)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    // MARK: - Azioni

    private func export() {
        let file = Backup.makeFile(exercises: exercises, workouts: customWorkouts, sessions: sessions)

        guard let url = Backup.write(file) else {
            report("Non riesco a creare il file di backup.")
            return
        }

        exportFile = ExportFile(url: url)
    }

    private func handleFile(_ result: Result<[URL], Error>) {
        switch result {
        case .success(let urls):
            guard let url = urls.first else { return }

            let scoped = url.startAccessingSecurityScopedResource()
            defer {
                if scoped { url.stopAccessingSecurityScopedResource() }
            }

            guard let data = try? Data(contentsOf: url) else {
                report("Non riesco a leggere il file scelto.")
                return
            }

            do {
                let file = try Backup.parse(data)

                if mode == .replace {
                    pendingFile = file
                    showReplaceConfirm = true
                } else {
                    apply(file, mode: .merge)
                }
            } catch {
                report((error as? LocalizedError)?.errorDescription ?? "Il file non è un backup di Mobilità e Core.")
            }
        case .failure:
            report("Non riesco ad aprire il file scelto.")
        }
    }

    private func apply(_ file: BackupFile, mode: Backup.RestoreMode) {
        let outcome = Backup.restore(file, mode: mode, context: modelContext)

        var text = "Ripristino completato: \(outcome.added) voci aggiunte"
        if outcome.skipped > 0 {
            text += ", \(outcome.skipped) già presenti e saltate"
        }
        if outcome.removed > 0 {
            text += ". Dati precedenti rimossi: \(outcome.removed)."
        } else {
            text += "."
        }

        withAnimation(.snappy) {
            summary = text
        }
    }

    private func report(_ message: String) {
        errorMessage = message
        showError = true
    }
}
