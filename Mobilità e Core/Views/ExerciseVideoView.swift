//
//  ExerciseVideoView.swift
//  Mobilità e Core
//

import AVFoundation
import SwiftUI
import UIKit
import UniformTypeIdentifiers

extension Exercise {
    var hasVideo: Bool {
        videoData != nil
    }
}

/// I video pesano: il file temporaneo viene scritto una volta per esercizio.
enum ExerciseVideoCache {
    private static var storage: [String: URL] = [:]

    static func url(for exercise: Exercise) -> URL? {
        let key = "\(exercise.uid)-\(exercise.videoData?.count ?? 0)"
        if let cached = storage[key], FileManager.default.fileExists(atPath: cached.path) {
            return cached
        }

        guard let data = exercise.videoData else { return nil }

        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("esercizio-\(exercise.uid).mp4")

        do {
            try data.write(to: url, options: .atomic)
            storage[key] = url
            return url
        } catch {
            return nil
        }
    }

    static func clear(uid: String) {
        storage = storage.filter { !$0.key.hasPrefix("\(uid)-") }
    }
}

/// Video breve dell'esercizio: loop muto nel player, con pulsante play nel dettaglio.
struct ExerciseVideoView: View {
    let exercise: Exercise
    var height: CGFloat = 180
    var autoplay: Bool = false

    @State private var player: AVPlayer?
    @State private var observer: NSObjectProtocol?
    @State private var isPlaying = false

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(Color.black)

            if let player {
                PlayerSurface(player: player)

                if !autoplay {
                    Button {
                        toggle()
                    } label: {
                        Image(systemName: isPlaying ? "pause.fill" : "play.fill")
                            .font(.system(size: 22, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(width: 56, height: 56)
                            .background(.black.opacity(0.45), in: Circle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(isPlaying ? "Metti in pausa il video" : "Riproduci il video")
                }
            } else {
                ProgressView()
                    .tint(.white)
            }
        }
        .frame(height: height)
        .frame(maxWidth: .infinity)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(alignment: .bottomLeading) {
            Text(autoplay ? "Video · loop muto" : "Video")
                .font(.caption2.weight(.semibold))
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(.ultraThinMaterial, in: Capsule())
                .padding(8)
        }
        .onAppear { setup() }
        .onDisappear { teardown() }
    }

    private func setup() {
        guard player == nil, let url = ExerciseVideoCache.url(for: exercise) else { return }

        let item = AVPlayerItem(url: url)
        let player = AVPlayer(playerItem: item)
        player.isMuted = true
        player.actionAtItemEnd = .none
        self.player = player

        observer = NotificationCenter.default.addObserver(
            forName: AVPlayerItem.didPlayToEndTimeNotification,
            object: item,
            queue: .main
        ) { [weak player] _ in
            player?.seek(to: .zero)
            player?.play()
        }

        if autoplay {
            player.play()
            isPlaying = true
        }
    }

    private func teardown() {
        player?.pause()
        if let observer {
            NotificationCenter.default.removeObserver(observer)
        }
        observer = nil
        player = nil
        isPlaying = false
    }

    private func toggle() {
        guard let player else { return }

        if isPlaying {
            player.pause()
        } else {
            player.play()
        }

        isPlaying.toggle()
    }
}

/// Superficie video senza controlli di sistema, per il loop e il pulsante play.
struct PlayerSurface: UIViewRepresentable {
    let player: AVPlayer

    func makeUIView(context: Context) -> PlayerLayerView {
        let view = PlayerLayerView()
        view.backgroundColor = .clear
        view.playerLayer.videoGravity = .resizeAspect
        view.playerLayer.player = player
        return view
    }

    func updateUIView(_ uiView: PlayerLayerView, context: Context) {
        if uiView.playerLayer.player !== player {
            uiView.playerLayer.player = player
        }
    }
}

final class PlayerLayerView: UIView {
    override class var layerClass: AnyClass { AVPlayerLayer.self }

    var playerLayer: AVPlayerLayer {
        layer as! AVPlayerLayer
    }
}

/// Allega, sostituisce o rimuove il video breve di un esercizio.
struct VideoPickerField: View {
    @Binding var videoData: Data?

    @State private var showImporter = false
    @State private var errorMessage = ""
    @State private var showError = false

    private let maxSeconds = 30.5
    private let maxBytes = 40_000_000

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                Image(systemName: "film")
                    .font(.subheadline)
                    .foregroundStyle(Palette.accent)

                Text(videoData == nil ? "Nessun video" : "Video allegato")
                    .font(.subheadline.weight(.semibold))

                Spacer()

                if videoData != nil {
                    Button {
                        videoData = nil
                    } label: {
                        Text("Rimuovi")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(Palette.orange)
                    }
                    .buttonStyle(.plain)
                }
            }

            Button {
                showImporter = true
            } label: {
                Label(
                    videoData == nil ? "Aggiungi video" : "Sostituisci video",
                    systemImage: "square.and.arrow.down"
                )
                .font(.subheadline.weight(.semibold))
            }
            .buttonStyle(.bordered)
            .buttonBorderShape(.capsule)

            Text("Video mp4 da File, massimo 30 secondi. Resta sul dispositivo e non viene salvato nel file della scheda.")
                .font(.caption2)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .fileImporter(
            isPresented: $showImporter,
            allowedContentTypes: [.movie, .mpeg4Movie],
            allowsMultipleSelection: false
        ) { result in
            switch result {
            case .success(let urls):
                if let url = urls.first {
                    load(url)
                }
            case .failure:
                report("Non riesco ad aprire il video scelto.")
            }
        }
        .alert("Video non allegato", isPresented: $showError) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(errorMessage)
        }
    }

    private func load(_ url: URL) {
        Task { @MainActor in
            let scoped = url.startAccessingSecurityScopedResource()
            defer {
                if scoped { url.stopAccessingSecurityScopedResource() }
            }

            let asset = AVURLAsset(url: url)
            guard let duration = try? await asset.load(.duration) else {
                report("Non riesco a leggere il video.")
                return
            }

            let seconds = CMTimeGetSeconds(duration)
            guard seconds > 0, seconds <= maxSeconds else {
                report("Il video deve durare al massimo 30 secondi.")
                return
            }

            guard let data = try? Data(contentsOf: url) else {
                report("Non riesco a leggere il video.")
                return
            }

            guard data.count <= maxBytes else {
                report("Il video è troppo grande.")
                return
            }

            videoData = data
        }
    }

    private func report(_ message: String) {
        errorMessage = message
        showError = true
    }
}
