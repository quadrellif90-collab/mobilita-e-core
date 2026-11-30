//
//  ReminderView.swift
//  Mobilità e Core
//

import SwiftUI
import UIKit
import UserNotifications

struct ReminderView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL

    @AppStorage("reminderEnabled") private var storedEnabled = false
    @AppStorage("reminderDaysMask") private var storedDaysMask = 21
    @AppStorage("reminderHour") private var storedHour = 18
    @AppStorage("reminderMinute") private var storedMinute = 30

    @State private var enabled = false
    @State private var daysMask = 21
    @State private var time = Date()
    @State private var showTimePicker = false
    @State private var authorization: UNAuthorizationStatus = .notDetermined
    @State private var didLoad = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    toggleCard
                    daysCard
                        .opacity(enabled ? 1 : 0.55)
                    timeCard
                        .opacity(enabled ? 1 : 0.55)
                    noteCard
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 24)
            }
            .background(Palette.background)
            .navigationTitle("Promemoria")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        dismiss()
                    } label: {
                        Text("Annulla")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Palette.accent)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 6)
                            .background(Palette.accent.opacity(0.12), in: Capsule())
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        save()
                    } label: {
                        Text("Fatto")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 6)
                            .background(Palette.accent, in: Capsule())
                    }
                }
            }
            .task {
                load()
                authorization = await WorkoutReminders.status()
                if storedEnabled {
                    await WorkoutReminders.apply(
                        enabled: true,
                        daysMask: storedDaysMask,
                        hour: storedHour,
                        minute: storedMinute
                    )
                }
            }
            .onChange(of: enabled) { _, isOn in
                guard isOn else { return }
                Task {
                    await WorkoutReminders.requestAuthorization()
                    authorization = await WorkoutReminders.status()
                }
            }
            .sheet(isPresented: $showTimePicker) {
                timePickerSheet
            }
        }
    }

    // MARK: - Card

    private var toggleCard: some View {
        Toggle(isOn: $enabled) {
            VStack(alignment: .leading, spacing: 3) {
                Text("Promemoria settimanale")
                    .font(.title3.bold())
                    .foregroundStyle(.primary)
                Text("Un avviso prima dell'allenamento")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .tint(Palette.accent)
        .padding(18)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private var daysCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Giorni")
                .font(.title3.bold())

            HStack(spacing: 6) {
                ForEach(ReminderDay.allCases) { day in
                    Button {
                        toggle(day)
                    } label: {
                        Text(day.initial)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(isSelected(day) ? Color.white : Color.primary)
                            .frame(width: 38, height: 38)
                            .background(
                                isSelected(day) ? Palette.accent : Palette.inset,
                                in: Circle()
                            )
                    }
                    .buttonStyle(.plain)
                    .frame(maxWidth: .infinity)
                }
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private var timeCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Button {
                showTimePicker = true
            } label: {
                HStack(alignment: .firstTextBaseline) {
                    Text("Orario")
                        .font(.title3.bold())
                        .foregroundStyle(.primary)

                    Spacer()

                    Text(timeText)
                        .font(.system(size: 34, weight: .bold, design: .rounded))
                        .foregroundStyle(Palette.accent)
                        .monospacedDigit()
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            Text(summaryText)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private var noteCard: some View {
        HStack(alignment: .top, spacing: 14) {
            IconBadge(symbol: "bell", tint: Palette.accent, size: 44)

            VStack(alignment: .leading, spacing: 6) {
                if authorization == .denied {
                    Text("Le notifiche sono disattivate per questa app. Attivale nelle Impostazioni di iOS per ricevere il promemoria.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)

                    Button("Apri Impostazioni") {
                        if let url = URL(string: UIApplication.openSettingsURLString) {
                            openURL(url)
                        }
                    }
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Palette.accent)
                } else {
                    Text("Le notifiche restano su questo iPhone e puoi spegnerle in qualsiasi momento.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            Spacer(minLength: 0)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private var timePickerSheet: some View {
        NavigationStack {
            VStack {
                DatePicker("Orario", selection: $time, displayedComponents: .hourAndMinute)
                    .datePickerStyle(.wheel)
                    .labelsHidden()
                Spacer()
            }
            .padding()
            .navigationTitle("Orario del promemoria")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Fatto") { showTimePicker = false }
                        .fontWeight(.semibold)
                }
            }
        }
        .presentationDetents([.height(320)])
    }

    // MARK: - Testi

    private var timeText: String {
        time.formatted(date: .omitted, time: .shortened)
    }

    private var summaryText: String {
        let names = ReminderDay.allCases.compactMap { day in
            isSelected(day) ? day.name : nil
        }

        guard !names.isEmpty else {
            return "Nessun giorno scelto."
        }

        let list: String
        switch names.count {
        case 1:
            list = names[0]
        case 2:
            list = "\(names[0]) e \(names[1])"
        default:
            list = names.dropLast().joined(separator: ", ") + " e " + (names.last ?? "")
        }

        return "Promemoria alle \(timeText) di \(list)."
    }

    // MARK: - Azioni

    private func load() {
        guard !didLoad else { return }
        didLoad = true

        enabled = storedEnabled
        daysMask = storedDaysMask

        var components = DateComponents()
        components.hour = min(23, max(0, storedHour))
        components.minute = min(59, max(0, storedMinute))
        time = Calendar.current.date(from: components) ?? Date()
    }

    private func isSelected(_ day: ReminderDay) -> Bool {
        daysMask & (1 << day.rawValue) != 0
    }

    private func toggle(_ day: ReminderDay) {
        daysMask ^= (1 << day.rawValue)
    }

    private func save() {
        let components = Calendar.current.dateComponents([.hour, .minute], from: time)
        let hour = components.hour ?? 18
        let minute = components.minute ?? 30

        storedEnabled = enabled
        storedDaysMask = daysMask
        storedHour = hour
        storedMinute = minute

        Task {
            await WorkoutReminders.apply(enabled: enabled, daysMask: daysMask, hour: hour, minute: minute)
            authorization = await WorkoutReminders.status()
        }

        dismiss()
    }
}
