//
//  BodyMapView.swift
//  Mobilità e Core
//

import SwiftData
import SwiftUI

/// La mappa del corpo: le zone dei distretti davanti e dietro, da toccare.
struct BodyMapView: View {
    enum Mode {
        /// Quanto hai lavorato ogni distretto negli ultimi 28 giorni.
        case training
        /// Quanto fastidio hai segnato distretto per distretto.
        case pain
    }

    let mode: Mode

    @Query(sort: \WorkoutSession.startedAt, order: .reverse) private var sessions: [WorkoutSession]
    @Query(sort: \Exercise.name) private var exercises: [Exercise]

    @State private var showsBack = false
    @State private var selected: MuscleDistrict?

    private var minutes: [MuscleDistrict: Int] {
        BodyMap.minutes(sessions: sessions, exercises: exercises)
    }

    private var pain: [MuscleDistrict: Double] {
        BodyMap.pain(sessions: sessions)
    }

    private var strongest: Int {
        minutes.values.max() ?? 0
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                figureCard
                detailCard
                legend
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 28)
        }
        .background(Palette.background)
        .navigationTitle(mode == .training ? "La mappa del corpo" : "Mappa del dolore")
        .navigationBarTitleDisplayMode(.inline)
    }

    // MARK: - Figura

    private var figureCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Picker("Vista", selection: $showsBack) {
                Text("Davanti").tag(false)
                Text("Dietro").tag(true)
            }
            .pickerStyle(.segmented)

            GeometryReader { proxy in
                let size = proxy.size

                ZStack {
                    Image(systemName: "figure.stand")
                        .font(.system(size: size.height * 0.92))
                        .foregroundStyle(Color.primary.opacity(0.07))
                        .frame(width: size.width, height: size.height)

                    ForEach(BodyMap.zones) { zone in
                        ForEach(parts(of: zone).indices, id: \.self) { index in
                            partShape(
                                parts(of: zone)[index],
                                size: size,
                                district: zone.district
                            )
                        }
                    }
                }
            }
            .aspectRatio(0.5, contentMode: .fit)

            Text(mode == .training
                ? "Più è piena la zona, più tempo hai lavorato lì negli ultimi 28 giorni."
                : "Più è carica la zona, più fastidio hai segnato lì negli ultimi 28 giorni.")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private func parts(of zone: BodyZone) -> [BodyPart] {
        showsBack ? zone.back : zone.front
    }

    private func partShape(_ part: BodyPart, size: CGSize, district: MuscleDistrict) -> some View {
        let width = max(4, part.width * size.width)
        let height = max(4, part.height * size.height)
        let radius = part.isRound
            ? min(width, height) / 2
            : min(width, height) * 0.3
        let isSelected = selected == district

        return RoundedRectangle(cornerRadius: radius, style: .continuous)
            .fill(fill(for: district))
            .overlay {
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .strokeBorder(
                        isSelected ? Palette.accent : Color.white.opacity(0.35),
                        lineWidth: isSelected ? 2.5 : 1
                    )
            }
            .frame(width: width, height: height)
            .position(x: part.x * size.width, y: part.y * size.height)
            .onTapGesture {
                withAnimation(.snappy) {
                    selected = selected == district ? nil : district
                }
            }
            .accessibilityLabel(district.title)
    }

    private func fill(for district: MuscleDistrict) -> Color {
        switch mode {
        case .training:
            let value = minutes[district] ?? 0
            guard value > 0, strongest > 0 else { return Color.primary.opacity(0.06) }
            let step = Double(value) / Double(strongest)
            return Palette.teal.opacity(0.2 + 0.8 * step)
        case .pain:
            guard let level = pain[district] else { return Color.primary.opacity(0.06) }
            return Palette.rose.opacity(0.15 + 0.085 * level)
        }
    }

    // MARK: - Dettaglio

    private var detailCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let district = selected {
                HStack(spacing: 12) {
                    IconBadge(
                        symbol: mode == .training ? "figure.strengthtraining.functional" : "bandage",
                        tint: mode == .training ? Palette.teal : Palette.rose,
                        size: 42
                    )

                    VStack(alignment: .leading, spacing: 2) {
                        Text(district.title)
                            .font(.title3.bold())
                        Text(mode == .training ? "Ultimi 28 giorni" : "Fastidio segnato")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    Spacer(minLength: 0)

                    Button {
                        withAnimation(.snappy) {
                            selected = nil
                        }
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.tertiary)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Togli la zona")
                }

                if mode == .training {
                    HStack(spacing: 10) {
                        StatTile(value: "\(minutes[district] ?? 0)", label: "minuti")
                        StatTile(
                            value: "\(BodyMap.exerciseCount(for: district, exercises: exercises))",
                            label: "esercizi in libreria"
                        )
                    }
                } else {
                    HStack(spacing: 10) {
                        StatTile(
                            value: PainScale.text(pain[district] ?? 0),
                            label: "media su 10"
                        )
                        StatTile(
                            value: "\(BodyMap.painSessions(for: district, sessions: sessions))",
                            label: "sessioni con dolore"
                        )
                    }
                }

                Text(detailNote(for: district))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                Text(mode == .training
                    ? "Tocca una zona per vedere quanto l'hai lavorata e quanti esercizi ci sono in libreria."
                    : "Tocca una zona per vedere il fastidio medio e in quante sessioni l'hai segnato.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private func detailNote(for district: MuscleDistrict) -> String {
        switch mode {
        case .training:
            let value = minutes[district] ?? 0
            if value == 0 {
                return "Nessun minuto negli ultimi 28 giorni: se ti interessa, scegli una scheda che lavori su \(district.title.lowercased())."
            }
            return "Se il tempo qui è alto e il fastidio basso, puoi continuare; se il fastidio sale, alleggerisci il lavoro su \(district.title.lowercased())."
        case .pain:
            let level = pain[district] ?? 0
            if level == 0 {
                return "Nessun fastidio segnato qui nelle ultime quattro settimane."
            }
            if level >= 6 {
                return "Fastidio alto: valuta recupero e mobilità leggera prima di ricaricare \(district.title.lowercased())."
            }
            return "Fastidio sotto controllo: continua con gradualità e ricontrolla la prossima settimana."
        }
    }

    // MARK: - Legenda

    private var legend: some View {
        HStack(spacing: 6) {
            Text("Meno")
                .font(.caption2)
                .foregroundStyle(.secondary)

            ForEach(1...4, id: \.self) { step in
                RoundedRectangle(cornerRadius: 2, style: .continuous)
                    .fill(legendFill(step))
                    .frame(width: 12, height: 12)
            }

            Text("Più")
                .font(.caption2)
                .foregroundStyle(.secondary)

            Spacer(minLength: 0)

            Text(mode == .training ? "minuti" : "fastidio")
                .font(.caption2)
                .foregroundStyle(.tertiary)
        }
    }

    private func legendFill(_ step: Int) -> Color {
        let ratio = Double(step) / 4
        switch mode {
        case .training: return Palette.teal.opacity(0.2 + 0.8 * ratio)
        case .pain: return Palette.rose.opacity(0.15 + 0.85 * ratio)
        }
    }
}
