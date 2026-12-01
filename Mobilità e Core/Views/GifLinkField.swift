//
//  GifLinkField.swift
//  Mobilità e Core
//

import SwiftUI

/// Scarica una GIF animata da un link e la salva nell'esercizio.
struct GifLinkField: View {
    @Binding var gifData: Data?

    @State private var link = ""
    @State private var isLoading = false
    @State private var message: String?

    private var trimmedLink: String {
        link.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                Image(systemName: "link")
                    .font(.footnote)
                    .foregroundStyle(Palette.accent)
                    .frame(width: 24)

                TextField("Incolla il link di una GIF animata", text: $link)
                    .font(.subheadline)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .keyboardType(.URL)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(Palette.inset, in: RoundedRectangle(cornerRadius: 14, style: .continuous))

            HStack(spacing: 10) {
                Button {
                    Task { await download() }
                } label: {
                    Label("Scarica GIF", systemImage: "arrow.down.circle")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .controlSize(.large)
                .buttonBorderShape(.capsule)
                .tint(Palette.accent)
                .disabled(trimmedLink.isEmpty || isLoading)

                if isLoading {
                    ProgressView()
                }

                if gifData != nil {
                    Button(role: .destructive) {
                        gifData = nil
                        message = nil
                    } label: {
                        Text("Togli")
                            .font(.subheadline.weight(.semibold))
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.large)
                    .buttonBorderShape(.capsule)
                }
            }

            if let message {
                Text(message)
                    .font(.footnote)
                    .foregroundStyle(Palette.orange)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func download() async {
        guard let url = URL(string: trimmedLink), url.scheme?.lowercased() == "https" else {
            message = "Serve un link https che punti al file della GIF."
            return
        }

        isLoading = true
        message = nil
        defer { isLoading = false }

        do {
            let (data, response) = try await URLSession.shared.data(from: url)

            guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
                message = "Il link non risponde: controlla che sia il file della GIF."
                return
            }

            guard data.count <= 12_000_000 else {
                message = "La GIF è troppo grande: scegline una sotto i 12 MB."
                return
            }

            let isGif = data.starts(with: [0x47, 0x49, 0x46, 0x38])
                || (http.value(forHTTPHeaderField: "Content-Type") ?? "").contains("image/gif")

            guard isGif else {
                message = "Questo link non è una GIF animata."
                return
            }

            gifData = data
        } catch {
            message = "Non riesco a scaricare la GIF: \(error.localizedDescription)"
        }
    }
}
