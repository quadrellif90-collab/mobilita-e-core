//
//  BodyZonePicker.swift
//  Mobilità e Core
//
//  La scelta della zona sulla figura del corpo, con i piccoli muscoli.
//

import SwiftUI

/// La figura del corpo per scegliere la zona: davanti e dietro, i distretti e
/// i piccoli muscoli, anche quelli nascosti sotto gli altri. Con `single` si
/// sceglie una zona sola, altrimenti le zone possono essere più di una.
struct BodyZonePicker: View {
    @Binding var selection: Set<MuscleDistrict>
    @Binding var spots: Set<MuscleSpot>

    var single = false
    var tint: Color = Palette.rose
    var title: String = "Scegli la zona"

    @Environment(\.dismiss) private var dismiss
    @State private var showsBack = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                figureCard
                spotCard
                selectionCard
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 28)
        }
        .background(Palette.background)
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Fatto") { dismiss() }
                    .fontWeight(.semibold)
            }
        }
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
                        .font(.system(size: size.height * 0.86))
                        .foregroundStyle(Color.primary.opacity(0.07))
                        .frame(width: size.width, height: size.height)

                    ForEach(BodyMap.zones) { zone in
                        ForEach(Array(parts(of: zone).enumerated()), id: \.offset) { _, part in
                            zoneShape(part, size: size, district: zone.district)
                        }
                    }

                    ForEach(MuscleSpot.allCases) { spot in
                        ForEach(
                            Array(BodyMap.spotParts(for: spot, back: showsBack).enumerated()),
                            id: \.offset
                        ) { _, part in
                            spotShape(part, size: size, spot: spot)
                        }
                    }
                }
            }
            .aspectRatio(0.55, contentMode: .fit)

            Text("Tocca un distretto, oppure uno dei puntini: i puntini sono i piccoli muscoli, anche quelli nascosti sotto gli altri. «Dietro» mostra schiena, glutei, polpacci e i muscoli profondi.")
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

    private func zoneShape(_ part: BodyPart, size: CGSize, district: MuscleDistrict) -> some View {
        let width = max(14, part.width * size.width)
        let height = max(12, part.height * size.height)
        let radius = part.isRound ? min(width, height) / 2 : min(width, height) * 0.3
        let isSelected = selection.contains(district)

        return RoundedRectangle(cornerRadius: radius, style: .continuous)
            .fill(isSelected ? tint.opacity(0.45) : Color.primary.opacity(0.09))
            .overlay {
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .strokeBorder(
                        isSelected ? tint : Color.white.opacity(0.45),
                        lineWidth: isSelected ? 2 : 1
                    )
            }
            .frame(width: width, height: height)
            .contentShape(Rectangle())
            .position(x: part.x * size.width, y: part.y * size.height)
            .onTapGesture {
                withAnimation(.snappy) { pick(district) }
            }
            .accessibilityLabel(district.title)
            .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func spotShape(_ part: BodyPart, size: CGSize, spot: MuscleSpot) -> some View {
        let width = max(8, part.width * size.width)
        let height = max(8, part.height * size.height)
        let dot = min(width, height)
        let isSelected = spots.contains(spot)

        return Circle()
            .fill(isSelected ? tint : Color.primary.opacity(spot.isDeep ? 0.3 : 0.45))
            .overlay {
                Circle()
                    .strokeBorder(Color.white.opacity(isSelected ? 0.9 : 0.6), lineWidth: 1)
            }
            .frame(width: dot, height: dot)
            .frame(width: 34, height: 34)
            .contentShape(Circle())
            .position(x: part.x * size.width, y: part.y * size.height)
            .onTapGesture {
                withAnimation(.snappy) { pick(spot) }
            }
            .accessibilityLabel(spot.label)
            .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    // MARK: - Piccoli muscoli

    private var spotCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Text("Piccoli muscoli")
                    .font(.headline)

                Spacer(minLength: 8)

                if !spots.isEmpty {
                    Text("\(spots.count) scelti")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }
            }

            if selection.isEmpty {
                Text("Scegli prima un distretto: qui compaiono i suoi piccoli muscoli, anche quelli nascosti, da scegliere uno per uno.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                FlowLayout(spacing: 8) {
                    ForEach(availableSpots) { spot in
                        FilterChip(
                            text: spot.label,
                            isSelected: spots.contains(spot),
                            tint: tint
                        ) {
                            withAnimation(.snappy) { pick(spot) }
                        }
                    }
                }
                .padding(.vertical, 4)

                Text("Un piccolo muscolo scelto tiene scelto anche il suo distretto: qui puoi essere più preciso della sola zona, per esempio «ginocchia, vasto mediale».")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    /// I piccoli muscoli dei distretti scelti, uno dopo l'altro.
    private var availableSpots: [MuscleSpot] {
        MuscleDistrict.allCases
            .filter { selection.contains($0) }
            .flatMap { MuscleSpot.spots(for: $0) }
    }

    // MARK: - La scelta

    private var selectionCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(single ? "La zona scelta" : "Le zone scelte")
                .font(.headline)

            if selection.isEmpty {
                Text(single
                    ? "Nessuna zona scelta: tocca la figura, oppure un piccolo muscolo."
                    : "Nessuna zona scelta: tocca la figura, oppure un piccolo muscolo.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                FlowLayout(spacing: 8) {
                    ForEach(MuscleDistrict.allCases.filter { selection.contains($0) }) { district in
                        FilterChip(text: district.title, isSelected: true, tint: tint) {
                            withAnimation(.snappy) { pick(district) }
                        }
                    }
                }
                .padding(.vertical, 4)

                if !spots.isEmpty {
                    Text("Piccoli muscoli: \(spotsText)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Button {
                    withAnimation(.snappy) {
                        selection = []
                        spots = []
                    }
                } label: {
                    Label("Togli tutto", systemImage: "xmark.circle")
                        .font(.subheadline.weight(.semibold))
                }
                .buttonStyle(.bordered)
                .controlSize(.large)
                .buttonBorderShape(.capsule)
                .tint(Color.secondary)
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private var spotsText: String {
        MuscleSpot.allCases
            .filter { spots.contains($0) }
            .map(\.label)
            .joined(separator: ", ")
    }

    // MARK: - Tocco

    private func pick(_ district: MuscleDistrict) {
        if selection.contains(district) {
            selection.remove(district)
            spots = spots.filter { $0.district != district }
            return
        }

        if single {
            selection = [district]
            spots = spots.filter { $0.district == district }
        } else {
            selection.insert(district)
        }
    }

    private func pick(_ spot: MuscleSpot) {
        if spots.contains(spot) {
            spots.remove(spot)
            return
        }

        if single {
            selection = [spot.district]
            spots = spots.filter { $0.district == spot.district }
        } else {
            selection.insert(spot.district)
        }

        spots.insert(spot)
    }
}
