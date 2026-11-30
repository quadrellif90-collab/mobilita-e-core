//
//  CloudSyncMonitor.swift
//  Mobilità e Core
//

import CoreData
import Foundation
import Observation

/// Stato della sincronizzazione con CloudKit, mostrato nelle impostazioni.
@Observable
final class CloudSyncMonitor {
    static let shared = CloudSyncMonitor()

    enum Status: Equatable {
        case idle
        case syncing
        case synced
        case error(String)
    }

    private(set) var status: Status = .idle
    private(set) var lastEventDate: Date?
    private(set) var lastEventKind: String?
    private(set) var containerError: String?

    private var observer: NSObjectProtocol?

    private init() {
        startObserving()
    }

    deinit {
        if let observer {
            NotificationCenter.default.removeObserver(observer)
        }
    }

    var accountAvailable: Bool {
        FileManager.default.ubiquityIdentityToken != nil
    }

    func reportContainerError(_ message: String) {
        containerError = message
        status = .error(message)
    }

    private func startObserving() {
        observer = NotificationCenter.default.addObserver(
            forName: NSPersistentCloudKitContainer.eventChangedNotification,
            object: nil,
            queue: .main
        ) { [weak self] notification in
            guard
                let event = notification.userInfo?[NSPersistentCloudKitContainer.eventNotificationUserInfoKey]
                    as? NSPersistentCloudKitContainer.Event
            else { return }
            self?.update(with: event)
        }
    }

    private func update(with event: NSPersistentCloudKitContainer.Event) {
        lastEventKind = kindName(event.type)

        guard let endDate = event.endDate else {
            status = .syncing
            return
        }

        lastEventDate = endDate

        if event.succeeded {
            status = .synced
        } else {
            status = .error(event.error?.localizedDescription ?? "Errore sconosciuto.")
        }
    }

    private func kindName(_ type: NSPersistentCloudKitContainer.EventType) -> String {
        switch type {
        case .setup: return "Preparazione"
        case .import: return "Importazione"
        case .export: return "Esportazione"
        @unknown default: return "Sincronizzazione"
        }
    }
}
