//
//  YouTubeMediaView.swift
//  Mobilità e Core
//

import SwiftUI
import WebKit

/// Lettura dei link di YouTube: id, indirizzo del lettore e copertina.
enum YouTubeLink {
    /// La ricerca della dimostrazione di un esercizio, senza caricare video.
    static func searchURL(query: String) -> URL? {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }

        var components = URLComponents(string: "https://www.youtube.com/results")
        components?.queryItems = [
            URLQueryItem(name: "search_query", value: "\(trimmed) esercizio come si fa")
        ]
        return components?.url
    }

    static func videoID(from link: String) -> String? {
        let trimmed = link.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }

        if trimmed.count == 11, !trimmed.contains("/"), !trimmed.contains(".") {
            return clean(trimmed)
        }

        guard let url = URL(string: trimmed) else { return nil }
        let host = url.host?.lowercased() ?? ""
        let parts = url.path.split(separator: "/").map(String.init)

        if host.contains("youtu.be") {
            return parts.first.flatMap(clean)
        }

        if let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
           let id = components.queryItems?.first(where: { $0.name == "v" })?.value,
           !id.isEmpty {
            return clean(id)
        }

        if let index = parts.firstIndex(where: { $0 == "embed" || $0 == "shorts" || $0 == "live" }),
           index + 1 < parts.count {
            return clean(parts[index + 1])
        }

        return nil
    }

    /// L'id di YouTube sono undici caratteri fra lettere, cifre, trattino e
    /// trattino basso: il resto viene scartato, così il link resta quello giusto
    /// e il testo incollato non può aggiungere pezzi all'indirizzo.
    private static func clean(_ id: String) -> String? {
        let allowed = CharacterSet(charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_")
        guard id.count == 11, id.unicodeScalars.allSatisfy({ allowed.contains($0) }) else {
            return nil
        }
        return id
    }

    static func embedURL(for id: String) -> URL? {
        guard let id = clean(id) else { return nil }
        return URL(string: "https://www.youtube.com/embed/\(id)?playsinline=1&rel=0&modestbranding=1&mute=1&loop=1&playlist=\(id)")
    }

    static func watchURL(for id: String) -> URL? {
        guard let id = clean(id) else { return nil }
        return URL(string: "https://www.youtube.com/watch?v=\(id)")
    }

    static func thumbnailURL(for id: String) -> URL? {
        guard let id = clean(id) else { return nil }
        return URL(string: "https://img.youtube.com/vi/\(id)/hqdefault.jpg")
    }
}

/// Il lettore di YouTube dentro l'app, senza uscire dalla sessione.
struct YouTubePlayerView: UIViewRepresentable {
    let videoID: String
    var autoplay = false

    func makeUIView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.allowsInlineMediaPlayback = true
        configuration.mediaTypesRequiringUserActionForPlayback = autoplay ? [] : .all

        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.isOpaque = false
        webView.backgroundColor = .clear
        webView.scrollView.isScrollEnabled = false
        webView.scrollView.bounces = false
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        guard let url = YouTubeLink.embedURL(for: videoID) else { return }
        guard webView.url != url else { return }
        webView.load(URLRequest(url: url))
    }
}

/// La copertina del video con il pulsante play: il video si apre a schermo pieno.
struct YouTubeVideoView: View {
    let videoID: String

    @State private var showPlayer = false

    var body: some View {
        Button {
            showPlayer = true
        } label: {
            ZStack {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(Palette.inset)

                if let url = YouTubeLink.thumbnailURL(for: videoID) {
                    AsyncImage(url: url) { image in
                        image
                            .resizable()
                            .scaledToFill()
                    } placeholder: {
                        ProgressView()
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                }

                Circle()
                    .fill(Color.black.opacity(0.45))
                    .frame(width: 48, height: 48)

                Image(systemName: "play.fill")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(.white)
            }
            .frame(height: 180)
            .frame(maxWidth: .infinity)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Guarda il video dell'esercizio")
        .sheet(isPresented: $showPlayer) {
            NavigationStack {
                YouTubePlayerView(videoID: videoID, autoplay: true)
                    .background(Palette.background)
                    .navigationTitle("Video")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .topBarTrailing) {
                            Button("Chiudi") { showPlayer = false }
                        }
                    }
            }
        }
    }
}

/// Il campo per incollare il link di YouTube di un esercizio.
struct YouTubeLinkField: View {
    @Binding var link: String

    @State private var draft = ""
    @State private var message: String?

    private var trimmedDraft: String {
        draft.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                Image(systemName: "play.rectangle")
                    .font(.footnote)
                    .foregroundStyle(Palette.accent)
                    .frame(width: 24)

                TextField("Incolla il link di YouTube", text: $draft)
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
                    save()
                } label: {
                    Label("Salva link", systemImage: "checkmark")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .buttonBorderShape(.capsule)
                .tint(Palette.accent)
                .disabled(trimmedDraft.isEmpty)

                if !link.isEmpty {
                    Button {
                        link = ""
                        draft = ""
                        message = nil
                    } label: {
                        Text("Togli")
                            .font(.subheadline.weight(.semibold))
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.large)
                    .buttonBorderShape(.capsule)
                    .tint(Palette.accent)
                }
            }

            if let message {
                Text(message)
                    .font(.footnote)
                    .foregroundStyle(Palette.orange)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .onAppear {
            if draft.isEmpty {
                draft = link
            }
        }
    }

    private func save() {
        guard YouTubeLink.videoID(from: trimmedDraft) != nil else {
            message = "Questo link non contiene un video di YouTube."
            return
        }

        link = trimmedDraft
        message = nil
    }
}
