//
//  SettingsView.swift
//  Mobilità e Core
//

import SwiftUI

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss

    @AppStorage("playerSound") private var sound = true
    @AppStorage("playerHaptics") private var haptics = true
    @AppStorage("playerCountdown") private var countdown = 5
    @AppStorage("reminderEnabled") private var reminderEnabled = false
    @AppStorage("reminderDaysMask") private var reminderDaysMask = 21
    @AppStorage("reminderHour") private var reminderHour = 18
    @AppStorage("reminderMinute") private var reminderMinute = 30
    @AppStorage("ownedEquipmentMask") private var ownedEquipment = OwnedEquipment.allMask

    @State private var showReminders = false
    @State private var showBackup = false

    /// Accende o spegne un attrezzo fra quelli che hai.
    private func binding(for equipment: Equipment) -> Binding<Bool> {
        Binding(
            get: { OwnedEquipment.owns(equipment, mask: ownedEquipment) },
            set: { isOn in
                let bit = 1 << OwnedEquipment.index(of: equipment)
                if isOn {
                    ownedEquipment |= bit
                } else {
                    ownedEquipment &= ~bit
                }
            }
        )
    }

    private var reminderSummary: String {
        guard reminderEnabled, reminderDaysMask != 0 else { return "Disattivato" }

        let names = ReminderDay.allCases.compactMap { day in
            reminderDaysMask & (1 << day.rawValue) != 0 ? day.shortName : nil
        }
        let time = String(format: "%02d:%02d", reminderHour, reminderMinute)
        return "\(names.joined(separator: ", ")) · \(time)"
    }

    private var monitor: CloudSyncMonitor {
        CloudSyncMonitor.shared
    }

    private var syncSymbol: String {
        if monitor.containerError != nil { return "exclamationmark.icloud" }
        guard monitor.accountAvailable else { return "icloud.slash" }
        switch monitor.status {
        case .idle: return "icloud"
        case .syncing: return "icloud.and.arrow.up"
        case .synced: return "checkmark.icloud"
        case .error: return "exclamationmark.icloud"
        }
    }

    private var syncTint: Color {
        if monitor.containerError != nil { return Palette.orange }
        guard monitor.accountAvailable else { return Palette.orange }
        switch monitor.status {
        case .synced: return Palette.green
        case .error: return Palette.orange
        default: return Palette.accent
        }
    }

    private var syncTitle: String {
        if monitor.containerError != nil { return "Sincronizzazione non attiva" }
        guard monitor.accountAvailable else { return "iCloud non disponibile" }
        switch monitor.status {
        case .idle: return "Sincronizzazione attiva"
        case .syncing: return "Sincronizzazione in corso…"
        case .synced: return "Sincronizzato"
        case .error: return "Errore di sincronizzazione"
        }
    }

    private var syncMessage: String {
        if let error = monitor.containerError {
            return "I dati restano su questo dispositivo. \(error)"
        }
        guard monitor.accountAvailable else {
            return "Accedi a iCloud nelle Impostazioni del dispositivo per sincronizzare libreria, schede e storico."
        }
        switch monitor.status {
        case .idle:
            return "I dati si allineano al prossimo scambio con iCloud."
        case .syncing:
            return "Scambio dati con il database privato in corso."
        case .synced:
            if let date = monitor.lastEventDate {
                let kind = monitor.lastEventKind ?? "Sincronizzazione"
                return "\(kind) completata alle \(date.formatted(date: .omitted, time: .shortened))."
            }
            return "Dati allineati con il tuo iCloud."
        case .error(let reason):
            return reason
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Player") {
                    Toggle("Suoni", isOn: $sound)
                    Toggle("Vibrazione", isOn: $haptics)
                    Picker("Countdown iniziale", selection: $countdown) {
                        Text("3 secondi").tag(3)
                        Text("5 secondi").tag(5)
                        Text("10 secondi").tag(10)
                    }
                }

                Section("Sessione") {
                    Label("Lo schermo resta acceso durante l'allenamento.", systemImage: "sun.max")
                        .font(.footnote)
                    Label("L'audio segue l'interruttore del silenzioso.", systemImage: "speaker.slash")
                        .font(.footnote)
                }

                Section {
                    HStack(spacing: 12) {
                        Image(systemName: Equipment.corpoLibero.symbol)
                            .font(.subheadline)
                            .foregroundStyle(Palette.accent)
                            .frame(width: 26)

                        VStack(alignment: .leading, spacing: 2) {
                            Text("Corpo libero")
                                .font(.subheadline)
                            Text("Sempre disponibile")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.vertical, 2)

                    ForEach(Equipment.allCases) { equipment in
                        if equipment != .corpoLibero {
                            Toggle(equipment.title, isOn: binding(for: equipment))
                        }
                    }
                } header: {
                    Text("I miei attrezzi")
                } footer: {
                    Text("Servono al filtro «I miei attrezzi» della Libreria e al dettaglio delle schede, che segna le voci da fare con un attrezzo che non hai.")
                }

                Section("Promemoria") {
                    Button {
                        showReminders = true
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: "bell.badge")
                                .font(.subheadline)
                                .foregroundStyle(Palette.accent)
                                .frame(width: 26)

                            VStack(alignment: .leading, spacing: 2) {
                                Text("Promemoria di allenamento")
                                    .font(.subheadline)
                                    .foregroundStyle(.primary)
                                Text(reminderSummary)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }

                            Spacer()

                            Image(systemName: "chevron.right")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.tertiary)
                        }
                    }
                }

                Section("Backup") {
                    Button {
                        showBackup = true
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: "archivebox")
                                .font(.subheadline)
                                .foregroundStyle(Palette.accent)
                                .frame(width: 26)

                            VStack(alignment: .leading, spacing: 2) {
                                Text("Backup completo")
                                    .font(.subheadline)
                                    .foregroundStyle(.primary)
                                Text("Esporta o ripristina esercizi, schede e storico")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }

                            Spacer()

                            Image(systemName: "chevron.right")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.tertiary)
                        }
                    }
                }

                Section("Integrazioni") {
                    NavigationLink {
                        IntegrationsView()
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: "heart.text.square")
                                .font(.subheadline)
                                .foregroundStyle(Palette.accent)
                                .frame(width: 26)

                            VStack(alignment: .leading, spacing: 2) {
                                Text("Integrazioni")
                                    .font(.subheadline)
                                    .foregroundStyle(.primary)
                                Text("Apple Salute, carico e prossima seduta")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }

                            Spacer()

                            Image(systemName: "chevron.right")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.tertiary)
                        }
                    }
                }

                Section("iCloud") {
                    HStack(alignment: .top, spacing: 12) {
                        Image(systemName: syncSymbol)
                            .font(.title3)
                            .foregroundStyle(syncTint)
                            .frame(width: 26)

                        VStack(alignment: .leading, spacing: 3) {
                            Text(syncTitle)
                                .font(.subheadline.weight(.semibold))
                            Text(syncMessage)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .padding(.vertical, 2)

                    Text("Libreria, esercizi personali, schede e storico si sincronizzano con il tuo database privato di iCloud.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                Section("Informazioni") {
                    HStack {
                        Text("Versione")
                        Spacer()
                        Text("1.0")
                            .foregroundStyle(.secondary)
                    }
                    .font(.footnote)
                }
            }
            .navigationTitle("Impostazioni")
            .navigationBarTitleDisplayMode(.inline)
            .sheet(isPresented: $showReminders) {
                ReminderView()
            }
            .sheet(isPresented: $showBackup) {
                BackupView()
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Fatto") { dismiss() }
                }
            }
        }
    }
}
