//
//  GifPickerField.swift
//  Mobilità e Core
//

import PhotosUI
import SwiftUI
import UIKit
import UniformTypeIdentifiers

/// Allega, sostituisce o rimuove la GIF di esecuzione di un esercizio.
struct GifPickerField: View {
    @Binding var gifData: Data?

    @State private var showImporter = false
    @State private var photoItem: PhotosPickerItem?
    @State private var previewImage: UIImage?
    @State private var errorMessage = ""
    @State private var showError = false

    private let maxBytes = 15_000_000

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            previewSection
            actionButtons

            Text("Meglio un file GIF animato (max 15 MB). Da Foto l'animazione può diventare un'immagine fissa.")
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .onAppear {
            updatePreview()
        }
        .onChange(of: gifData?.count) { _, _ in
            updatePreview()
        }
        .fileImporter(
            isPresented: $showImporter,
            allowedContentTypes: [.gif, .image],
            allowsMultipleSelection: false
        ) { result in
            handleImporter(result)
        }
        .onChange(of: photoItem) { _, item in
            loadPhoto(item)
        }
        .alert("GIF non caricata", isPresented: $showError) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(errorMessage)
        }
    }

    @ViewBuilder
    private var previewSection: some View {
        if let previewImage {
            ZStack(alignment: .topTrailing) {
                AnimatedImageView(image: previewImage)
                    .frame(height: 150)
                    .frame(maxWidth: .infinity)
                    .background(Palette.inset)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))

                Button {
                    gifData = nil
                    self.previewImage = nil
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.title3)
                        .symbolRenderingMode(.hierarchical)
                        .foregroundStyle(.white)
                        .padding(8)
                }
                .accessibilityLabel("Rimuovi GIF")
            }
        }
    }

    private var actionButtons: some View {
        HStack(spacing: 10) {
            Button {
                showImporter = true
            } label: {
                Label(previewImage == nil ? "Aggiungi GIF" : "Sostituisci GIF", systemImage: "photo.badge.plus")
                    .font(.subheadline.weight(.semibold))
            }
            .buttonStyle(.bordered)
            .buttonBorderShape(.capsule)

            PhotosPicker(selection: $photoItem, matching: .images) {
                Label("Da Foto", systemImage: "photo")
                    .font(.subheadline.weight(.semibold))
            }
            .buttonStyle(.bordered)
            .buttonBorderShape(.capsule)
        }
    }

    private func updatePreview() {
        guard let data = gifData else {
            previewImage = nil
            return
        }
        previewImage = UIImage(data: data)
    }

    private func handleImporter(_ result: Result<[URL], Error>) {
        switch result {
        case .success(let urls):
            guard let url = urls.first else { return }
            loadFile(url)
        case .failure:
            report("Non riesco ad aprire il file scelto.")
        }
    }

    private func loadFile(_ url: URL) {
        let scoped = url.startAccessingSecurityScopedResource()
        defer {
            if scoped { url.stopAccessingSecurityScopedResource() }
        }

        guard let data = try? Data(contentsOf: url) else {
            report("Non riesco a leggere il file.")
            return
        }
        guard data.count <= maxBytes else {
            report("Il file supera i 15 MB.")
            return
        }
        gifData = data
        previewImage = UIImage(data: data)
    }

    private func loadPhoto(_ item: PhotosPickerItem?) {
        guard let item else { return }
        Task {
            do {
                let data = try await item.loadTransferable(type: Data.self)
                if let data, data.count <= maxBytes {
                    gifData = data
                    previewImage = UIImage(data: data)
                } else {
                    report("Non riesco a caricare l'immagine scelta.")
                }
            } catch {
                report("Non riesco a caricare l'immagine scelta.")
            }
            photoItem = nil
        }
    }

    private func report(_ message: String) {
        errorMessage = message
        showError = true
    }
}
