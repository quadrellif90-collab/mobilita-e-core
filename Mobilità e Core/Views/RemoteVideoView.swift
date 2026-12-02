//
//  RemoteVideoView.swift
//  Mobilità e Core
//

import AVFoundation
import SwiftUI
import UIKit

/// Un video che arriva da internet, in loop e muto come la GIF.
struct RemoteVideoView: UIViewRepresentable {
    let url: URL

    func makeUIView(context: Context) -> RemotePlayerContainer {
        let view = RemotePlayerContainer()
        view.play(url: url)
        return view
    }

    func updateUIView(_ uiView: RemotePlayerContainer, context: Context) { }
}

/// Il riquadro che riproduce il video remoto in loop.
final class RemotePlayerContainer: UIView {
    private let player = AVQueuePlayer()
    private var looper: AVPlayerLooper?
    private let playerLayer = AVPlayerLayer()

    override init(frame: CGRect) {
        super.init(frame: frame)

        backgroundColor = .black
        player.isMuted = true
        playerLayer.videoGravity = .resizeAspect
        layer.addSublayer(playerLayer)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) non è supportato")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        playerLayer.frame = bounds
    }

    func play(url: URL) {
        let item = AVPlayerItem(url: url)
        looper = AVPlayerLooper(player: player, templateItem: item)
        playerLayer.player = player
        player.play()
    }
}
