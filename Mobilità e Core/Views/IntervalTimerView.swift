//
//  IntervalTimerView.swift
//  Mobilità e Core
//

import SwiftUI

struct IntervalTimerView: View {
    @Environment(\.dismiss) private var dismiss

    @AppStorage("intervalWork") private var work = 30
    @AppStorage("intervalRest") private var rest = 15
    @AppStorage("intervalRounds") private var rounds = 8
    @AppStorage("playerCountdown") private var countdown = 5

    @State private var timerWorkout: Workout?
    @State private var showPlayer = false

    private var totalMinutes: Int {
        max(0, Int((Double(max(0, work) * max(1, rounds)) / 60.0).rounded()))
    }

    private var totalText: String {
        if totalMinutes == 0 { return "Meno di un minuto" }
        return totalMinutes == 1 ? "1 minuto totale" : "\(totalMinutes) minuti totali"
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    valuesCard
                    summaryCard
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 24)
            }
            .background(Palette.background)
            .navigationTitle("Timer intervalli")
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
                        start()
                    } label: {
                        Text("Avvia")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 6)
                            .background(Palette.accent, in: Capsule())
                    }
                }
            }
            .safeAreaInset(edge: .bottom) { bottomBar }
            .fullScreenCover(isPresented: $showPlayer) {
                if let timerWorkout {
                    PlayerView(workout: timerWorkout)
                }
            }
        }
    }

    // MARK: - Valori

    private var valuesCard: some View {
        HStack(spacing: 0) {
            column(
                value: "\(work)",
                unit: "s",
                label: "lavoro",
                canDecrement: work > 5,
                canIncrement: work < 300,
                decrement: { work = max(5, work - 5) },
                increment: { work = min(300, work + 5) }
            )

            Divider()
                .frame(height: 112)

            column(
                value: "\(rest)",
                unit: "s",
                label: "recupero",
                canDecrement: rest > 0,
                canIncrement: rest < 180,
                decrement: { rest = max(0, rest - 5) },
                increment: { rest = min(180, rest + 5) }
            )

            Divider()
                .frame(height: 112)

            column(
                value: "\(rounds)",
                unit: "",
                label: "giri",
                canDecrement: rounds > 1,
                canIncrement: rounds < 20,
                decrement: { rounds = max(1, rounds - 1) },
                increment: { rounds = min(20, rounds + 1) }
            )
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 14)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private func column(
        value: String,
        unit: String,
        label: String,
        canDecrement: Bool,
        canIncrement: Bool,
        decrement: @escaping () -> Void,
        increment: @escaping () -> Void
    ) -> some View {
        VStack(spacing: 8) {
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text(value)
                    .font(.system(size: 38, weight: .bold, design: .rounded))
                    .foregroundStyle(Palette.accent)
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)

                if !unit.isEmpty {
                    Text(unit)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Palette.accent)
                }
            }

            Text(label)
                .font(.subheadline)
                .foregroundStyle(.secondary)

            HStack(spacing: 0) {
                stepButton(symbol: "minus", enabled: canDecrement, action: decrement)

                Rectangle()
                    .fill(Palette.accent.opacity(0.18))
                    .frame(width: 1, height: 18)

                stepButton(symbol: "plus", enabled: canIncrement, action: increment)
            }
            .padding(.vertical, 2)
            .background(Palette.accent.opacity(0.10), in: Capsule())
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 6)
    }

    private func stepButton(symbol: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Palette.accent)
                .frame(maxWidth: .infinity)
                .frame(height: 30)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
        .opacity(enabled ? 1 : 0.35)
    }

    private var summaryCard: some View {
        HStack(spacing: 14) {
            IconBadge(symbol: "timer", tint: Palette.accent, size: 48)

            VStack(alignment: .leading, spacing: 3) {
                Text(totalText)
                    .font(.title3.bold())

                Menu {
                    ForEach([3, 5, 10], id: \.self) { value in
                        Button("\(value) secondi") { countdown = value }
                    }
                } label: {
                    HStack(spacing: 4) {
                        Text("Countdown \(countdown) secondi")
                            .font(.subheadline)
                        Image(systemName: "chevron.up.chevron.down")
                            .font(.caption2.weight(.bold))
                    }
                    .foregroundStyle(.secondary)
                }
            }

            Spacer(minLength: 0)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    // MARK: - Avvio

    private var bottomBar: some View {
        HStack(spacing: 10) {
            feature(symbol: "speaker.wave.2", label: "Beep")

            Divider()
                .frame(height: 26)

            feature(symbol: "iphone.radiowaves.left.and.right", label: "Vibrazione")

            Divider()
                .frame(height: 26)

            feature(symbol: "sun.max", label: "Schermo acceso")

            Spacer(minLength: 4)

            Button {
                start()
            } label: {
                Text("Avvia timer")
                    .font(.headline)
                    .padding(.horizontal, 4)
                    .padding(.vertical, 4)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .buttonBorderShape(.capsule)
            .tint(Palette.accent)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
        .padding(.horizontal, 20)
        .padding(.bottom, 8)
        .background(Palette.background)
    }

    private func feature(symbol: String, label: String) -> some View {
        VStack(spacing: 4) {
            Image(systemName: symbol)
                .font(.subheadline)
            Text(label)
                .font(.caption2)
        }
        .foregroundStyle(.secondary)
    }

    private func start() {
        let block = BlockPlan(
            phase: .lavoro,
            exerciseID: "interval-timer",
            name: "Intervallo",
            symbol: "timer",
            district: .fullBody,
            mode: .durata,
            sets: max(1, rounds),
            reps: 0,
            workSeconds: max(5, work),
            restSeconds: max(0, rest)
        )

        timerWorkout = Workout(
            title: "Timer intervalli",
            subtitle: "Lavoro \(work) s · recupero \(rest) s · \(rounds) giri",
            focus: "Intervalli a tempo",
            goal: .tonificazione,
            isPreset: false,
            blocks: [block]
        )

        showPlayer = true
    }
}
