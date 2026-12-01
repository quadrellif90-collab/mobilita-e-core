//
//  ApiKeyManager.swift
//  Mobilità e Core
//
//  Chiavi delle integrazioni nel portachiavi del dispositivo.
//

import Foundation
import Security

/// Legge, salva e rimuove le chiavi delle integrazioni dal portachiavi.
///
/// Le chiavi non stanno mai nei sorgenti, in un file dell'app, nei valori
/// predefiniti o nell'iCloud: solo nel portachiavi, raggiungibile dall'app su
/// questo iPhone e protetto dal blocco dello schermo.
final class ApiKeyManager {

    static let shared = ApiKeyManager()

    private init() { }

    /// Nome del servizio nel portachiavi: l'identificativo dell'app.
    private var service: String {
        Bundle.main.bundleIdentifier ?? "Mobilit--e-Core"
    }

    // MARK: - Lettura

    /// Legge una chiave dal portachiavi; nil se non c'è.
    func get(key: String) -> String? {
        guard let data = data(for: key) else { return nil }
        return String(data: data, encoding: .utf8)
    }

    /// Dice se la chiave c'è e non è vuota.
    func has(key: String) -> Bool {
        guard let value = get(key: key) else { return false }
        return !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    // MARK: - Scrittura

    /// Salva una chiave nel portachiavi, sostituendo quella che c'era.
    /// Con un valore vuoto toglie la chiave, così non resta niente nel portachiavi.
    @discardableResult
    func save(key: String, value: String) -> Bool {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return remove(key: key) }
        guard let data = trimmed.data(using: .utf8) else { return false }

        let item: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: key,
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        ]

        SecItemDelete(query(for: key) as CFDictionary)

        return SecItemAdd(item as CFDictionary, nil) == errSecSuccess
    }

    /// Rimuove una chiave dal portachiavi.
    @discardableResult
    func remove(key: String) -> Bool {
        let status = SecItemDelete(query(for: key) as CFDictionary)
        return status == errSecSuccess || status == errSecItemNotFound
    }

    // MARK: - Portachiavi

    private func query(for key: String) -> [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: key
        ]
    }

    private func data(for key: String) -> Data? {
        var lookup = query(for: key)
        lookup[kSecReturnData as String] = true
        lookup[kSecMatchLimit as String] = kSecMatchLimitOne

        var result: CFTypeRef?
        guard SecItemCopyMatching(lookup as CFDictionary, &result) == errSecSuccess else {
            return nil
        }

        return result as? Data
    }
}
