//
//  ClinicalPlanView.swift
//  Mobilità e Core
//
//  Le indicazioni del fisioterapista: zona, fastidio e movimenti.
//

import SwiftUI

/// Quello che ha indicato il fisioterapista o il medico: la zona che fa male,
/// quanto, i movimenti da fare e quelli da evitare. Il generatore li segue.
struct ClinicalPlanView: View {
    @Environment(\.dismiss) private var dismiss

    @State private var plan: ClinicalPlan = ClinicalPlan.load() ?? ClinicalPlan()

    /// Vero quando la schermata si apre prima di comporre la settimana.
    var prompt = false

    init(prompt: Bool = false) {
        self.prompt = prompt
    }

    var body: some View {
        Form {
            if prompt {
                promptSection
            }
            districtSection
            wantedSection
            avoidedSection
            noteSection
            summarySection
        }
        .navigationTitle("Fisioterapista")
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: plan) { _, value in
            value.save()
        }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Fatto") { dismiss() }
                    .fontWeight(.semibold)
            }
        }
    }

    // MARK: - Prima di generare

    /// Perché la schermata si apre da sola prima di comporre la settimana.
    private var promptSection: some View {
        Section {
            Text("Prima di comporre la settimana, segna qui quello che ha detto il fisioterapista: la scheda nasce già senza gli esercizi che peggiorano l'infortunio.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        } header: {
            Text("Prima di generare")
        } footer: {
            Text("Se non hai indicazioni, premi «Fatto»: la settimana si compone come sempre.")
        }
    }

    // MARK: - Zona e fastidio

    private var districtSection: some View {
        Section {
            Picker("Zona indicata", selection: districtBinding) {
                Text("Nessuna").tag(MuscleDistrict?.none)

                ForEach(MuscleDistrict.allCases) { district in
                    Text(district.title).tag(MuscleDistrict?.some(district))
                }
            }

            Stepper(value: $plan.painLevel, in: 0...10) {
                HStack(spacing: 8) {
                    Text("Fastidio indicato")
                    Spacer(minLength: 8)
                    Text(plan.painLevel == 0 ? "nessuno" : "\(plan.painLevel) su 10")
                        .foregroundStyle(PainScale.tint(for: plan.painLevel))
                        .monospacedDigit()
                }
            }
        } header: {
            Text("Cosa ha detto il dottore")
        } footer: {
            Text("La zona indicata diventa un distretto da proteggere: il generatore non mette esercizi che la caricano, come per i tuoi limiti.")
        }
    }

    private var districtBinding: Binding<MuscleDistrict?> {
        Binding(
            get: { plan.district },
            set: { plan.districtRaw = $0?.rawValue ?? "" }
        )
    }

    // MARK: - Movimenti

    private var wantedSection: some View {
        Section {
            FlowLayout(spacing: 8) {
                ForEach(MovementType.allCases) { type in
                    FilterChip(
                        text: type.title,
                        isSelected: plan.doRaws.contains(type.rawValue),
                        tint: type.tint
                    ) {
                        toggle(type, wanted: true)
                    }
                }
            }
            .padding(.vertical, 4)
        } header: {
            Text("Movimenti da fare")
        } footer: {
            Text("Gli esercizi con questi movimenti vengono scelti per primi nella settimana e nella routine di oggi.")
        }
    }

    private var avoidedSection: some View {
        Section {
            FlowLayout(spacing: 8) {
                ForEach(MovementType.allCases) { type in
                    FilterChip(
                        text: type.title,
                        isSelected: plan.avoidRaws.contains(type.rawValue),
                        tint: Palette.rose
                    ) {
                        toggle(type, wanted: false)
                    }
                }
            }
            .padding(.vertical, 4)
        } header: {
            Text("Movimenti da evitare")
        } footer: {
            Text("Gli esercizi che fanno solo questi movimenti restano fuori dal generatore; un movimento non può stare in entrambi gli elenchi.")
        }
    }

    /// Accende o spegne un movimento, tenendolo in un elenco solo.
    private func toggle(_ type: MovementType, wanted: Bool) {
        if wanted {
            plan.avoidRaws.removeAll { $0 == type.rawValue }
            if !plan.doRaws.contains(type.rawValue) {
                plan.doRaws.append(type.rawValue)
            }
        } else {
            plan.doRaws.removeAll { $0 == type.rawValue }
            if !plan.avoidRaws.contains(type.rawValue) {
                plan.avoidRaws.append(type.rawValue)
            }
        }
    }

    // MARK: - Nota e riepilogo

    private var noteSection: some View {
        Section {
            TextField(
                "Cosa ha scritto il fisioterapista",
                text: $plan.note,
                axis: .vertical
            )
            .lineLimit(2...5)
        } header: {
            Text("Nota")
        }
    }

    private var summarySection: some View {
        Section {
            Text(plan.summary)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            Button(role: .destructive) {
                ClinicalPlan.clear()
                plan = ClinicalPlan()
            } label: {
                Label("Togli le indicazioni", systemImage: "trash")
            }
            .disabled(!plan.isActive)
        } header: {
            Text("Come sta adesso")
        }
    }
}
