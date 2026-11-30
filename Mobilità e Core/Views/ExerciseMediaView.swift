//
//  ExerciseMediaView.swift
//  Mobilità e Core
//

import SwiftUI
import UIKit

extension Exercise {
    /// GIF inclusa nel bundle con il nome dell'esercizio (Resources/<uid>.gif).
    var bundledGifURL: URL? {
        Bundle.main.url(forResource: uid, withExtension: "gif")
    }

    var hasMedia: Bool {
        gifData != nil || bundledGifURL != nil
    }
}

/// Le GIF pesano: le immagini decodificate restano in memoria.
enum ExerciseImageCache {
    private static var storage: [String: UIImage] = [:]

    static func image(for exercise: Exercise) -> UIImage? {
        let key = "\(exercise.uid)-\(exercise.gifData?.count ?? 0)"
        if let cached = storage[key] { return cached }

        var image: UIImage?
        if let data = exercise.gifData {
            image = UIImage(data: data)
        } else if let url = exercise.bundledGifURL, let data = try? Data(contentsOf: url) {
            image = UIImage(data: data)
        }

        if let image { storage[key] = image }
        return image
    }

    static func clear(uid: String) {
        storage = storage.filter { !$0.key.hasPrefix("\(uid)-") }
    }
}

struct ExerciseMediaView: View {
    let exercise: Exercise
    var height: CGFloat = 160
    var showsBadge: Bool = true

    private var image: UIImage? {
        ExerciseImageCache.image(for: exercise)
    }

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(exercise.category.tint.opacity(0.10))

            if let image {
                AnimatedImageView(image: image)
                    .padding(4)
            } else {
                VStack(spacing: 8) {
                    Image(systemName: exercise.symbol)
                        .font(.system(size: 44, weight: .light))
                        .foregroundStyle(exercise.category.tint)
                    Text("Nessuna GIF")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .frame(height: height)
        .frame(maxWidth: .infinity)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(alignment: .bottomLeading) {
            if showsBadge, image != nil {
                Text("Esecuzione")
                    .font(.caption2.weight(.semibold))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(.ultraThinMaterial, in: Capsule())
                    .padding(8)
            }
        }
    }
}

/// Mostra una GIF animata (o un'immagine fissa) con UIImageView.
struct AnimatedImageView: UIViewRepresentable {
    let image: UIImage

    func makeUIView(context: Context) -> UIImageView {
        let view = UIImageView(image: image)
        view.contentMode = .scaleAspectFit
        view.clipsToBounds = true
        view.backgroundColor = .clear
        return view
    }

    func updateUIView(_ uiView: UIImageView, context: Context) {
        if uiView.image != image {
            uiView.image = image
        }
        uiView.startAnimating()
    }
}
