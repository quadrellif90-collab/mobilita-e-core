//
//  WeekRecapView.swift
//  Mobilità e Core
//
//  Il riepilogo della settimana: cosa hai fatto e cosa conviene la prossima.
//

import SwiftData
import SwiftUI

/// La settimana appena passata in una schermata: sedute, minuti, giorni,
/// distretti, fastidio, obiettivi e il consiglio per la settimana dopo.
struct WeekRecapView: View {
    @Query(sort: \WorkoutSession.startedAt, order: .reverse) private var sessions: [WorkoutSession]
    @Query(sort: \Exercise.name) private var exercises: [Exercise]

    @AppStorage("weeklySessionGoal") private var sessionGoal = 4
    @AppStorage("weeklyMinuteGoal") private var minuteGoal = 240

    @State private var weekOffset = 0
    @State private var shareItem: Share?

    private struct Share: Identifiable {
        let id = UUID()
        let items: [Any]
    }

    private var recap: WeekRecap {
        WeekRecapPlanner.recap(
            sessions: sessions,
            exercises: exercises,
            weekOffset: weekOffset,
            sessionGoal: sessionGoal,
            minuteGoal: minuteGoal
        )
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                weekCard
                statsCard
                goalsCard
                districtsCard
                verdictCard
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 28)
        }
        .background(Palette.background)
        .navigationTitle("La settimana")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    shareItem = Share(items: [recap.shareText])
                } label: {
                    Image(systemName: "square.and.arrow.up")
                }
                .accessibilityLabel("Condividi il riepilogo")
            }
        }
        .sheet(item: $shareItem) { item in
            ShareSheet(items: item.items)
        }
    }

    // MARK: - La settimana

    private var weekCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 8) {
                Button {
                    withAnimation(.snappy) { weekOffset -= 1 }
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.subheadline.weight(.semibold))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Settimana prima")

                Spacer(minLength: 6)

                VStack(spacing: 1) {
                    Text(weekTitle)
                        .font(.headline)
                    Text(recap.start.formatted(.dateTime.day().month(.wide)))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer(minLength: 6)

                Button {
                    withAnimation(.snappy) { weekOffset += 1 }
                } label: {
                    Image(systemName: "chevron.right")
                        .font(.subheadline.weight(.semibold))
                }
                .buttonStyle(.plain)
                .disabled(weekOffset >= 0)
                .accessibilityLabel("Settimana dopo")
            }
            .foregroundStyle(Palette.accent)

            HStack(spacing: 6) {
                ForEach(0..<7, id: \.self) { index in
                    let active = recap.activeDays[index]
                    VStack(spacing: 6) {
                        Circle()
                            .fill(active ? Palette.accent : Color.clear)
                            .overlay {
                                Circle()
                                    .stroke(
                                        active ? Color.clear : Color.primary.opacity(0.18),
                                        lineWidth: 1.5
                                    )
                            }
                            .frame(width: 22, height: 22)
                        Text(weekday(index))
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("\(weekday(index)), \(active ? "allenato" : "riposo")")
                }
            }

            Text(recap.changeText.capitalized + ".")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private var weekTitle: String {
        switch weekOffset {
        case 0: return "Questa settimana"
        case -1: return "La settimana scorsa"
        default: return weekOffset > 0 ? "Settimana futura" : "\(abs(weekOffset)) settimane fa"
        }
    }

    private func weekday(_ index: Int) -> String {
        let symbols = Calendar.current.shortWeekdaySymbols
        // Da lunedì: il calendario parte da domenica.
        let position = (index + 1) % 7
        return symbols[position].capitalized
    }

    // MARK: - Numeri

    private var statsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                StatTile(value: "\(recap.sessions.count)", label: "sedute", tint: Palette.accent)
                StatTile(value: "\(recap.minutes)", label: "minuti", tint: Palette.accent)
                StatTile(value: "\(recap.sets)", label: "serie", tint: Palette.accent)
            }

            if let pain = recap.painAverage {
                HStack(spacing: 10) {
                    StatTile(
                        value: PainScale.text(pain),
                        label: "fastidio medio",
                        tint: PainScale.tint(for: Int(pain.rounded()))
                    )
                    StatTile(
                        value: "\(recap.activeDayCount)",
                        label: "giorni allenati",
                        tint: Palette.accent
                    )
                }
            } else {
                StatTile(
                    value: "\(recap.activeDayCount)",
                    label: "giorni allenati",
                    tint: Palette.accent
                )
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    // MARK: - Obiettivi

    private var goalsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Obiettivi della settimana")
                    .font(.headline)
                Spacer(minLength: 8)
                if recap.isGoalMet {
                    TagChip(text: "raggiunti", tint: Palette.green)
                }
            }

            goalRow(
                title: "Sedute",
                value: "\(recap.sessions.count) di \(recap.sessionGoal)",
                progress: recap.sessionProgress,
                tint: Palette.accent
            )

            goalRow(
                title: "Minuti",
                value: "\(recap.minutes) di \(recap.minuteGoal)",
                progress: recap.minuteProgress,
                tint: Palette.indigo
            )

            NavigationLink {
                WeeklyGoalsView()
            } label: {
                Label("Cambia gli obiettivi", systemImage: "target")
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .controlSize(.large)
            .buttonBorderShape(.capsule)
            .tint(Palette.accent)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private func goalRow(title: String, value: String, progress: Double, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                Spacer(minLength: 8)
                Text(value)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }

            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Palette.inset)
                    Capsule()
                        .fill(tint)
                        .frame(width: max(4, proxy.size.width * progress))
                }
            }
            .frame(height: 8)
        }
        .accessibilityElement(children: .combine)
    }

    // MARK: - Distretti

    @ViewBuilder
    private var districtsCard: some View {
        if !recap.districts.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                Text("Dove hai lavorato")
                    .font(.headline)

                ForEach(recap.districts.prefix(4), id: \.district) { item in
                    HStack(spacing: 10) {
                        Text(item.district.title)
                            .font(.subheadline)
                        Spacer(minLength: 8)
                        Text("\(item.minutes) min")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .monospacedDigit()
                    }
                }

                Text("I minuti vengono dagli esercizi della settimana, per distretto.")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        }
    }

    // MARK: - Il verdetto

    private var verdictCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                IconBadge(
                    symbol: recap.isGoalMet ? "checkmark.seal" : "calendar.badge.clock",
                    tint: recap.isGoalMet ? Palette.green : Palette.amber,
                    size: 42
                )

                Text(recap.verdict)
                    .font(.title3.bold())
                    .fixedSize(horizontal: false, vertical: true)

                Spacer(minLength: 0)
            }

            Text(recap.advice)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }
}
