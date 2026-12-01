//
//  ProgressPhoto.swift
//  Mobilità e Core
//

import Foundation
import SwiftData
import UIKit

enum PhotoPosture: String, Codable, CaseIterable, Identifiable {
    case davanti, lato

    var id: String { rawValue }

    var title: String {
        switch self {
        case .davanti: return "Davanti"
        case .lato: return "Di lato"
        }
    }

    var symbol: String {
        switch self {
        case .davanti: return "person.fill"
        case .lato: return "person.fill"
        }
    }
}

/// Una foto dei progressi per mese e postura, salvata sul dispositivo.
@Model
final class ProgressPhoto {
    var uid: UUID = UUID()
    var monthStart: Date = Date()
    var postureRaw: String = PhotoPosture.davanti.rawValue
    var createdAt: Date = Date()
    @Attribute(.externalStorage) var imageData: Data?

    init(monthStart: Date, posture: PhotoPosture, imageData: Data?) {
        self.uid = UUID()
        self.monthStart = monthStart
        self.postureRaw = posture.rawValue
        self.createdAt = Date()
        self.imageData = imageData
    }

    var posture: PhotoPosture {
        PhotoPosture(rawValue: postureRaw) ?? .davanti
    }
}

/// Le foto pesano: le immagini decodificate restano in memoria.
enum ProgressPhotoImageCache {
    private static var storage: [String: UIImage] = [:]

    static func image(for photo: ProgressPhoto) -> UIImage? {
        let key = "\(photo.uid.uuidString)-\(photo.imageData?.count ?? 0)"
        if let cached = storage[key] { return cached }

        guard let data = photo.imageData, let image = UIImage(data: data) else { return nil }
        storage[key] = image
        return image
    }

    static func clear(uid: UUID) {
        storage = storage.filter { !$0.key.hasPrefix(uid.uuidString) }
    }
}
