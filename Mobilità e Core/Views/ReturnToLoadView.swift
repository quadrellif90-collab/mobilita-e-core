//
//  ReturnToLoadView.swift
//  Mobilità e Core
//
//  Il ritorno al carico dopo l'infortunio, in tre tappe.
//

import SwiftUI

/// Il ritorno al carico in tre tappe: mobilità dolce, carico leggero e carico
/// pieno, guidate dal fastidio indicato dal fisioterapista e dalla zona da
/// proteggere. Il ritorno cominciato resta nelle preferenze del telefono.
struct ReturnToLoadView: View {
    @Environment(\.dismiss) private var dismiss

    @State private var clinical = ClinicalPlan.load()
    @State private var plan = ReturnToLoad.load()

    private var pain: Int { clinical?.painLevel ?? 0 }

    private var stage: ReturnStage {
        ReturnToLoadPlanner.stage(for: pain)
    }

    private var district: MuscleDistrict? {
        clinical?.district ?? plan?.district
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                headerCard

                if let plan {
                    activeCard(plan)
                }

                ForEach(ReturnStage.allCases) { item in
                    stageCard(item)
                }

                actionCard
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 28)
        }
        .background(Palette.background)
        .navigationTitle("Ritorno al carico")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Fatto") { dismiss() }
                    .fontWeight(.semibold)
            }
        }
    }

    // MARK: - Da dove ripartire

    private var headerCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                IconBadge(symbol: "stairs", tint: Palette.rose, size: 42)

                VStack(alignment: .leading, spacing: 2) {
                    Text("Da dove ripartire")
                        .font(.title3.bold())
                    Text(painText)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: 0)
            }

            Text(ReturnToLoadPlanner.advice(stage, district: district))
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private var painText: String {
        guard let clinical, clinical.painLevel > 0 else {
            return "Nessun fastidio indicato: segnalo nelle indicazioni del fisioterapista, e il ritorno parte dal basso."
        }

        var parts = ["Fastidio indicato: \(clinical.painLevel) su 10"]
        if let district = clinical.district {
            parts.append(district.title.lowercased())
        }
        return parts.joined(separator: " · ")
    }

    // MARK: - Le tre tappe

    private func stageCard(_ item: ReturnStage) -> some View {
        let isCurrent = item == stage

        return VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                IconBadge(
                    symbol: item.symbol,
                    tint: isCurrent ? Palette.rose : Palette.blue,
                    size: 40
                )

                VStack(alignment: .leading, spacing: 2) {
                    Text(item.title)
                        .font(.headline)
                    Text("Tappa \(item.rawValue) di \(ReturnStage.allCases.count)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer(minLength: 0)

                if isCurrent {
                    TagChip(text: "ora", tint: Palette.rose)
                }
            }

            Text(item.detail)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(item.title), \(isCurrent ? "tappa di oggi" : "altra tappa")")
    }

    // MARK: - Il ritorno

    private func activeCard(_ saved: ReturnToLoad) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                IconBadge(symbol: "calendar.badge.clock", tint: Palette.indigo, size: 38)

                VStack(alignment: .leading, spacing: 2) {
                    Text("Il ritorno è iniziato")
                        .font(.headline)
                    Text(saved.summary)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: 0)
            }

            Text("Settimane passate: \(saved.weeks). Avanza di una tappa quando il fastidio resta sotto quattro per tutta la settimana; se risale, torna indietro.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            Button(role: .destructive) {
                ReturnToLoad.clear()
                plan = ReturnToLoad.load()
            } label: {
                Label("Ricomincia il ritorno", systemImage: "arrow.counterclockwise")
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .controlSize(.large)
            .buttonBorderShape(.capsule)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private var actionCard: some View {
        VStack(spacing: 10) {
            Button {
                start()
            } label: {
                Label("Inizia il ritorno", systemImage: "figure.walk")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 4)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .buttonBorderShape(.capsule)
            .tint(Palette.rose)

            Text("Il ritorno comincia dalla tappa del fastidio di oggi e resta qui: la scheda della settimana non cambia da sola, così sei tu a decidere quando avanzare.")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private func start() {
        let started = ReturnToLoad(
            stageRaw: stage.rawValue,
            districtRaw: district?.rawValue ?? "",
            startedAt: Date()
        )

        started.save()
        plan = started
    }
}
